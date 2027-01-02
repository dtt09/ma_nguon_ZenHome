import { createHash, randomBytes, randomUUID, scrypt, timingSafeEqual } from 'node:crypto';
import type { Database } from 'sqlite3';
import { clientMachine, displayLabel } from './activityContext';

export const teamRoles = ['monitor', 'support', 'operations'] as const;
export type TeamRole = typeof teamRoles[number];
export type TeamIdentity = { id: string; username: string; displayName: string; role: TeamRole; permissions?: Permission[]; canManageAdmins?: boolean };
export type TeamSession = TeamIdentity & { sessionId: string; machine: string; authenticatedAt: number; expiresAt: number };
export const sessionRef = (id: string) => id.slice(0, 8).toUpperCase();
export const roleLabels: Record<TeamRole, string> = { monitor: 'Giám sát', support: 'Hỗ trợ', operations: 'Vận hành' };
export const isTeamToken = (token: string) => token.startsWith('zha1_');
const tokenHash = (s: string) => createHash('sha256').update(s).digest('hex');
const lifetime = 15 * 60_000;
const activationLifetime = 24 * 60 * 60_000;
const maxSessions = 8;
const isRole = (role: unknown): role is TeamRole => teamRoles.some(r => r === role);
const uuid = /^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/;
const cleanLogin = (v: unknown) => typeof v === 'string' ? v.trim().toLowerCase() : '';
const validLogin = (v: string) => /^[a-z][a-z0-9._-]{2,22}$/.test(v) && displayLabel(v) === v && !['root', 'master', 'admin', 'system', 'owner'].includes(v);
const passwordInput = (value: unknown): value is string => typeof value === 'string' && value.length > 0 && value.length <= 128;
const validPassword = (value: unknown): value is string =>
  passwordInput(value) && Array.from(value).length >= 12 && value.trim() === value && !/[\u0000-\u001f\u007f]/.test(value);
function describeMachine(ua?: string, alias?: unknown) {
  const machine = clientMachine(ua);
  if (alias === undefined || alias === '') return machine;
  const name = displayLabel(alias);
  if (typeof alias !== 'string' || name !== alias.trim().normalize('NFC') || !/^[\p{L}\p{N}][\p{L}\p{N} ._-]{0,27}$/u.test(name)) {
    throw new AccountError(400, 'Tên máy tối đa 28 ký tự. Hãy dùng chữ, số, dấu cách, chấm hoặc gạch nối.');
  }
  return machine + ' · “' + name + '”';
}
const invalid = () => new AccountError(401, 'Tài khoản, mật khẩu hoặc mã kích hoạt không hợp lệ.');
const stale = () => new AccountError(409, 'Tài khoản vừa thay đổi. Hãy tải lại danh sách.');
const passwordError = () => new AccountError(400, 'Mật khẩu mới cần từ 12 đến 128 ký tự, không có khoảng trắng ở hai đầu.');

export class AccountError extends Error {
  constructor(readonly status: number, message: string) { super(message); }
}

export function isAccountOwner(user: { uid: string; role: string; authMethod?: string } | undefined) {
  return user?.role === 'admin' && user.uid === 'admin' && (user.authMethod === 'shared' || user.authMethod === 'declared');
}

export function managesAccounts(user: Parameters<typeof isAccountOwner>[0] & { team?: TeamSession } | undefined) {
  return isAccountOwner(user) || Boolean(user?.role === 'admin' && user.authMethod === 'account' && user.team?.canManageAdmins);
}

export const permissionNames = ['logs', 'reports.read', 'reports.update', 'backups.read', 'backups.create'] as const;
export type Permission = typeof permissionNames[number];
const rights: Record<TeamRole, readonly Permission[]> = {
  monitor: ['logs'],
  support: ['logs', 'reports.read', 'reports.update'],
  operations: permissionNames,
};
export function accountPermissions(role: TeamRole, requested?: unknown): Permission[] {
  if (!isRole(role)) throw new AccountError(400, 'Quyền quản trị không hợp lệ.');
  if (requested === undefined) return [...rights[role]];
  if (!Array.isArray(requested) || requested.length > permissionNames.length ||
      requested.some(p => !rights[role].includes(p)) || new Set(requested).size !== requested.length ||
      (requested.includes('reports.update') && !requested.includes('reports.read')) ||
      (requested.includes('backups.create') && !requested.includes('backups.read'))) {
    throw new AccountError(400, 'Chọn quyền trong phạm vi vai trò và cấp quyền xem trước khi cho phép thay đổi.');
  }
  return rights[role].filter(p => requested.includes(p));
}
function storedPermissions(role: TeamRole, grants: string | null) {
  // A NULL value identifies accounts created before per-account restrictions were introduced.
  if (grants === null) return accountPermissions(role);
  return accountPermissions(role, JSON.parse(grants));
}

const denied = () => new AccountError(403, 'Chỉ chủ hệ thống được chỉ định admin cấp cao. Bạn chỉ được quản lý admin thường trong phạm vi quyền của mình.');
function seniorValue(value: unknown, fallback = false) {
  if (value === undefined) return fallback;
  if (typeof value !== 'boolean') throw new AccountError(400, 'Cấp quản trị không hợp lệ.');
  return value;
}

// A manager may neither act on a peer nor grant a role or an optional permission they do not hold.
function inScope(manager: TeamSession | undefined, role: TeamRole, permissions: Permission[], senior: boolean) {
  if (!manager) return true;
  return manager.canManageAdmins === true && !senior && teamRoles.indexOf(role) <= teamRoles.indexOf(manager.role)
    && permissions.every(key => manager.permissions?.includes(key));
}

// Dedicated accounts have an explicit API contract. All old, new and WebSocket admin operations default to denied.
export function permitsTeamRequest(role: TeamRole, method: string, url: string, permissions?: Permission[], canManageAdmins = false): boolean {
  const path = url.split('?', 1)[0];
  if (!isRole(role)) return false;
  const has = (permission: Permission) => rights[role].includes(permission) && (!permissions || permissions.includes(permission));
  if (canManageAdmins && ((path === '/api/v1/admin-accounts' && (method === 'GET' || method === 'POST')) ||
      (method === 'PATCH' && /^\/api\/v1\/admin-accounts\/[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/.test(path)))) return true;
  if (method === 'GET' && path === '/api/v1/system/server-logs') return has('logs');
  if (method === 'GET' && [
    '/api/v1/admin-accounts/me', '/api/v1/system/admin-activity',
    '/api/v1/system/operations-health', '/api/v1/system/activity-alerts',
  ].includes(path)) return true;
  if (method === 'POST' && ['/api/v1/auth/logout', '/api/v1/auth/confirm', '/api/v1/admin-accounts/password',
    '/api/v1/system/admin-activity/search'].includes(path)) return true;
  if (role === 'monitor') return false;
  if (method === 'GET' && path === '/api/v1/admin-accounts/reports') return has('reports.read');
  if (method === 'PATCH' && /^\/api\/v1\/admin-accounts\/reports\/[a-zA-Z0-9_-]{1,128}$/.test(path)) return has('reports.read') && has('reports.update');
  if (role !== 'operations' || !has('backups.read')) return false;
  return (has('backups.create') && method === 'POST' && path === '/api/v1/backup/trigger') ||
    (method === 'GET' && (path === '/api/v1/backup/list' || /^\/api\/v1\/backup\/preview\/[A-Za-z0-9_.-]{1,128}$/.test(path)));
}

const schema = `
  CREATE TABLE IF NOT EXISTS admin_accounts (
    id TEXT PRIMARY KEY, username TEXT NOT NULL UNIQUE COLLATE NOCASE, displayName TEXT NOT NULL,
    role TEXT NOT NULL CHECK(role IN ('monitor','support','operations')),
    enabled INTEGER NOT NULL DEFAULT 1 CHECK(enabled IN (0,1)),
    salt TEXT NOT NULL, passwordHash TEXT NOT NULL, activationUntil INTEGER,
    createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL, lastLoginAt INTEGER,
    version INTEGER NOT NULL DEFAULT 1, grants TEXT, senior INTEGER NOT NULL DEFAULT 0 CHECK(senior IN (0,1))
  );
  CREATE TRIGGER IF NOT EXISTS immutable_admin_username BEFORE UPDATE OF username ON admin_accounts
  WHEN NEW.username COLLATE BINARY <> OLD.username COLLATE BINARY BEGIN
    SELECT RAISE(ABORT, 'Immutable admin username');
  END;
  CREATE TABLE IF NOT EXISTS admin_sessions (
    id TEXT PRIMARY KEY, tokenHash TEXT NOT NULL UNIQUE, accountId TEXT NOT NULL, version INTEGER NOT NULL,
    machine TEXT NOT NULL, createdAt INTEGER NOT NULL, expiresAt INTEGER NOT NULL
  );
  CREATE INDEX IF NOT EXISTS idx_admin_sessions_user ON admin_sessions(accountId, createdAt);
  CREATE INDEX IF NOT EXISTS idx_admin_sessions_expiry ON admin_sessions(expiresAt);
  CREATE TRIGGER IF NOT EXISTS invalidate_admin_sessions AFTER UPDATE OF version ON admin_accounts
  WHEN NEW.version <> OLD.version BEGIN
    DELETE FROM admin_sessions WHERE accountId = NEW.id;
  END;
  CREATE TRIGGER IF NOT EXISTS trim_admin_sessions AFTER INSERT ON admin_sessions BEGIN
    DELETE FROM admin_sessions WHERE expiresAt <= NEW.createdAt;
    DELETE FROM admin_sessions WHERE accountId = NEW.accountId AND rowid NOT IN
      (SELECT rowid FROM admin_sessions WHERE accountId = NEW.accountId ORDER BY createdAt DESC, rowid DESC LIMIT ${maxSessions});
  END;
`;

interface Credentials extends TeamIdentity {
  grants: string | null; senior: number;
  enabled: number; salt: string; passwordHash: string; activationUntil: number | null; version: number;
}
type PublicAccount = TeamIdentity & {
  grants: string | null; senior: number;
  enabled: number; activationUntil: number | null; lastLoginAt: number | null; updatedAt: number; createdAt: number; version: number;
};
type SessionRow = { id: string; accountId: string; machine: string; createdAt: number; expiresAt: number };
const identity = (s: Credentials): TeamIdentity => ({
  id: s.id, username: s.username, displayName: s.displayName, role: s.role,
  permissions: storedPermissions(s.role, s.grants), canManageAdmins: s.senior === 1,
});

let busy = 0;
async function derive(password: string, salt: string) {
  if (busy >= 3) throw new AccountError(429, 'Máy chủ đang xác thực nhiều phiên. Hãy thử lại sau ít giây.');
  busy++;
  try {
    return await new Promise<Buffer>((resolve, reject) => {
      scrypt(password, Buffer.from(salt, 'hex'), 32, { N: 131072, r: 8, p: 1, maxmem: 192 * 1024 * 1024 },
        (err, data) => err ? reject(err) : resolve(data));
    });
  } finally { busy--; }
}

async function credentials(password: string) {
  const salt = randomBytes(16).toString('hex');
  return { salt, hash: (await derive(password, salt)).toString('hex') };
}

export function createAdminAccounts(database: () => Database, now = Date.now) {
  let current: Database | undefined, ready: Promise<void> | undefined;
  async function open() {
    const db = database();
    if (!ready || current !== db) {
      current = db;
      ready = new Promise<void>((resolve, reject) => db.exec(schema, err => {
        if (err) { reject(err); return; }
        db.all<{ name: string }>('PRAGMA table_info(admin_accounts)', (e, columns) => {
          if (e) { reject(e); return; }
          const migrations: string[] = [];
          if (!columns.some(col => col.name === 'grants')) migrations.push('ALTER TABLE admin_accounts ADD COLUMN grants TEXT');
          if (!columns.some(col => col.name === 'senior')) migrations.push('ALTER TABLE admin_accounts ADD COLUMN senior INTEGER NOT NULL DEFAULT 0 CHECK(senior IN (0,1))');
          if (!migrations.length) { resolve(); return; }
          db.exec(migrations.join(';'), e => e ? reject(e) : resolve());
        });
      }))
        .catch(e => { if (current === db) ready = undefined; throw e; });
    }
    await ready;
    return db;
  }
  async function run(sql: string, values: unknown[]) {
    const db = await open();
    return new Promise<number>((resolve, reject) => {
      db.run(sql, values, function (err) { if (err) reject(err); else resolve(this.changes); });
    });
  }
  async function get<T>(sql: string, values: unknown[]) {
    const db = await open();
    return new Promise<T | undefined>((resolve, reject) => db.get<T>(sql, values, (e, row) => e ? reject(e) : resolve(row)));
  }
  async function all<T>(sql: string, values: unknown[]) {
    const db = await open();
    return new Promise<T[]>((resolve, reject) => db.all<T>(sql, values, (e, rows) => e ? reject(e) : resolve(rows)));
  }
  // Re-check the acting session in the same SQLite statement as every delegated mutation.
  // A revocation or demotion during password hashing must prevent even an already-approved operation.
  function managerGuard(manager?: TeamSession) {
    if (!manager) return { clause: '1', args: [] };
    if (!manager.canManageAdmins) throw denied();
    return {
      clause: `EXISTS (SELECT 1 FROM admin_sessions ms JOIN admin_accounts ma ON ma.id=ms.accountId AND ma.version=ms.version
        WHERE ms.id=? AND ma.id=? AND ma.senior=1 AND ma.enabled=1 AND ma.activationUntil IS NULL AND ms.expiresAt>?)`,
      args: [manager.sessionId, manager.id, now()],
    };
  }
  async function list(manager?: TeamSession) {
    if (manager && !manager.canManageAdmins) throw denied();
    const at = now();
    const users = await all<PublicAccount>(`SELECT id, username, displayName, role, grants, senior, enabled, activationUntil, createdAt,
      updatedAt, lastLoginAt, version FROM admin_accounts ORDER BY username`, []);
    const sessions = await all<SessionRow>(`SELECT id, accountId, machine, createdAt, expiresAt FROM admin_sessions
      WHERE expiresAt > ? ORDER BY createdAt DESC`, [at]);
    const byUser = new Map<string, SessionRow[]>();
    for (const item of sessions) {
      if (!byUser.has(item.accountId)) byUser.set(item.accountId, []);
      byUser.get(item.accountId)!.push(item);
    }
    const accounts = users.map(({ grants, senior, ...row }) => ({
      ...row, canManageAdmins: senior === 1, permissions: storedPermissions(row.role, grants),
      enabled: Boolean(row.enabled), sessions: byUser.get(row.id) ?? [],
    })).filter(row => row.id !== manager?.id && inScope(manager, row.role, row.permissions, row.canManageAdmins));
    return { asOf: at, accounts, canAppoint: !manager };
  }
  async function create(data: { username?: unknown; displayName?: unknown; role?: unknown; permissions?: unknown; canManageAdmins?: unknown },
    manager?: TeamSession) {
    const username = cleanLogin(data?.username), displayName = displayLabel(data?.displayName);
    if (!validLogin(username)) throw new AccountError(400, 'Tên đăng nhập cần 3–23 ký tự, bắt đầu bằng chữ cái. Không dùng tên dành riêng hay số điện thoại.');
    if (!displayName || displayName !== String(data?.displayName).trim().normalize('NFC')) {
      throw new AccountError(400, 'Hãy nhập tên hiển thị tối đa 64 ký tự, không dùng email hay số điện thoại.');
    }
    if (!isRole(data?.role)) throw new AccountError(400, 'Quyền quản trị không hợp lệ.');
    const selected = accountPermissions(data.role, data.permissions);
    const senior = seniorValue(data.canManageAdmins);
    if (!inScope(manager, data.role, selected, senior)) throw denied();
    const code = randomBytes(18).toString('base64url');
    const { salt, hash } = await credentials(code);
    const at = now(), id = randomUUID(), activationUntil = at + activationLifetime;
    const guard = managerGuard(manager);
    const inserted = await run(`INSERT INTO admin_accounts
      (id, username, displayName, role, grants, senior, salt, passwordHash, activationUntil, createdAt, updatedAt)
      SELECT ?,?,?,?,?,?,?,?,?,?,? WHERE ${guard.clause} ON CONFLICT(username) DO NOTHING`,
      [id, username, displayName, data.role, JSON.stringify(selected), +senior, salt, hash, activationUntil, at, at, ...guard.args]);
    if (!inserted) throw new AccountError(409, 'Tên đăng nhập đã được sử dụng.');
    return { id, username, code, activationUntil, role: data.role, canManageAdmins: senior };
  }

  async function lookup(token: string): Promise<TeamSession | null> {
    if (!/^zha1_[A-Za-z0-9_-]{43}$/.test(token)) return null;
    const row = await get<TeamSession & { grants: string | null; senior: number }>(`SELECT a.id, a.username, a.displayName, a.role, a.grants, a.senior, s.id AS sessionId, s.machine, s.createdAt AS authenticatedAt, s.expiresAt
      FROM admin_sessions s JOIN admin_accounts a ON a.id = s.accountId AND a.version = s.version
      WHERE s.tokenHash = ? AND s.expiresAt > ? AND a.enabled = 1 AND a.activationUntil IS NULL`,
      [tokenHash(token), now()]);
    if (!row || !isRole(row.role)) return null;
    const { grants, senior, ...session } = row;
    return { ...session, canManageAdmins: senior === 1, permissions: storedPermissions(row.role, grants) };
  }

  async function login(data: { username?: unknown; password?: unknown; newPassword?: unknown; machineName?: unknown }, userAgent?: string) {
    const username = cleanLogin(data?.username);
    if (!validLogin(username) || !passwordInput(data?.password)) throw invalid();
    const machine = describeMachine(userAgent, data.machineName);
    const row = await get<Credentials>('SELECT * FROM admin_accounts WHERE username = ?', [username]);
    const proof = await derive(data.password, row?.salt ?? '0'.repeat(32));
    if (!row || !row.enabled || !isRole(row.role) || !timingSafeEqual(proof, Buffer.from(row.passwordHash, 'hex'))) throw invalid();
    let version = row.version;
    if (row.activationUntil !== null) {
      if (row.activationUntil <= now()) throw invalid();
      if (data.newPassword === undefined) return { changeRequired: true as const };
      if (!validPassword(data.newPassword) || data.password === data.newPassword) throw passwordError();
      const next = await credentials(data.newPassword);
      const at = now();
      const updated = await run(`UPDATE admin_accounts SET salt=?, passwordHash=?, activationUntil=NULL,
        version=version+1, updatedAt=? WHERE id=? AND version=? AND enabled=1 AND activationUntil>?`,
        [next.salt, next.hash, at, row.id, version, at]);
      if (!updated) throw invalid();
      version++;
    } else if (data.newPassword !== undefined) throw invalid();

    const token = 'zha1_' + randomBytes(32).toString('base64url');
    const sessionId = randomUUID(), at = now(), expiresAt = at + lifetime;
    const inserted = await run(`INSERT INTO admin_sessions (id, tokenHash, accountId, version, machine, createdAt, expiresAt)
      SELECT ?, ?, id, version, ?, ?, ? FROM admin_accounts WHERE id=? AND enabled=1 AND activationUntil IS NULL AND version=?`,
      [sessionId, tokenHash(token), machine, at, expiresAt, row.id, version]);
    if (!inserted) throw invalid();
    await run('UPDATE admin_accounts SET lastLoginAt=? WHERE id=? AND version=?', [at, row.id, version]);
    return { changeRequired: false as const, token, account: identity(row), machine, sessionRef: sessionRef(sessionId), expiresAt };
  }
  async function update(id: string, data: { version?: unknown; operation?: unknown; role?: unknown; displayName?: unknown;
    username?: unknown; expectedUsername?: unknown; permissions?: unknown; canManageAdmins?: unknown; sessionId?: unknown },
    manager?: TeamSession) {
    if (data && Object.prototype.hasOwnProperty.call(data, 'username')) {
      throw new AccountError(400, 'Tên đăng nhập cố định và không thể thay đổi sau khi tạo.');
    }
    if (!uuid.test(id) || !Number.isSafeInteger(data?.version) || (data.version as number) < 1) throw new AccountError(400, 'Thiếu phiên bản tài khoản.');
    const row = await get<PublicAccount>('SELECT id, username, displayName, role, grants, senior, enabled, version FROM admin_accounts WHERE id=?', [id]);
    if (manager && (!row || row.id === manager.id || !inScope(manager, row.role, storedPermissions(row.role, row.grants), row.senior === 1))) throw denied();
    if (!row || row.version !== data.version || (data.expectedUsername !== undefined && data.expectedUsername !== row.username)) throw stale();
    const action = data.operation;
    if (data.canManageAdmins !== undefined && action !== 'edit') throw new AccountError(400, 'Chỉ được thay đổi cấp quản trị khi sửa quyền.');
    const senior = seniorValue(data.canManageAdmins, row.senior === 1);
    if (manager && senior) throw denied();
    const promoting = senior && !row.senior;
    const demoting = !senior && row.senior === 1;
    const meta = { id, username: row.username };
    if (action === 'revokeSession') {
      if (typeof data.sessionId !== 'string' || !uuid.test(data.sessionId)) throw new AccountError(400, 'Phiên đăng nhập không hợp lệ.');
      const guard = managerGuard(manager);
      const changed = await run('DELETE FROM admin_sessions WHERE id=? AND accountId=? AND version=? AND expiresAt>? AND ' + guard.clause,
        [data.sessionId, id, row.version, now(), ...guard.args]);
      if (!changed) throw new AccountError(409, 'Phiên đã hết hạn hoặc bị thu hồi. Hãy tải lại danh sách.');
      return { ...meta, elevation: undefined, auditTarget: row.username + ' · #' + sessionRef(data.sessionId) };
    }
    let set = '', values: unknown[] = [], rightsChange = '';
    let issued: { code: string; activationUntil: number } | undefined;
    switch (action) {
      case 'edit': {
        const name = displayLabel(data.displayName);
        if (!name || name !== String(data.displayName).trim().normalize('NFC') || !isRole(data.role)) {
          throw new AccountError(400, 'Tên hiển thị hoặc quyền không hợp lệ.');
        }
        const before = storedPermissions(row.role, row.grants);
        // Legacy clients cannot silently re-enable disabled permissions when editing only a display name.
        const selected = accountPermissions(data.role, data.permissions === undefined && row.role === data.role ? before : data.permissions);
        if (!inScope(manager, data.role, selected, senior)) throw denied();
        if (name === row.displayName && data.role === row.role && before.join() === selected.join() && !promoting && !demoting) {
          throw new AccountError(400, 'Không có thay đổi.');
        }
        if (data.role === row.role && before.join() !== selected.join()) {
          const added = selected.filter(p => !before.includes(p)).length;
          const removed = before.filter(p => !selected.includes(p)).length;
          rightsChange = ' · +' + added + ' −' + removed + ' quyền';
        }
        set = 'displayName=?, role=?, grants=?, senior=?, '; values = [name, data.role, JSON.stringify(selected), +senior];
        if (promoting) {
          if (!row.enabled) throw new AccountError(409, 'Mở khóa tài khoản trước khi bổ nhiệm admin cấp cao.');
          // A previous manager may still know an unexpired activation code. Always rotate it on elevation.
          const code = randomBytes(18).toString('base64url');
          const { salt, hash } = await credentials(code);
          issued = { code, activationUntil: now() + activationLifetime };
          set += 'passwordHash=?, salt=?, activationUntil=?, ';
          values.push(hash, salt, issued.activationUntil);
        }
        break;
      }
      case 'lock':
      case 'unlock': {
        const enabled = action === 'unlock' ? 1 : 0;
        if (row.enabled === enabled) throw stale();
        set = 'enabled=?, '; values = [enabled];
        break;
      }
      case 'reset': {
        if (!row.enabled) throw new AccountError(409, 'Mở khóa tài khoản trước khi cấp mã mới.');
        const code = randomBytes(18).toString('base64url');
        const { salt, hash } = await credentials(code);
        issued = { code, activationUntil: now() + activationLifetime };
        set = 'passwordHash=?, salt=?, activationUntil=?, '; values = [hash, salt, issued.activationUntil];
        break;
      }
      case 'revokeAll': break;
      default: throw new AccountError(400, 'Thao tác không hợp lệ.');
    }
    // A version change and its revocation trigger run in the same SQLite statement.
    const guard = managerGuard(manager);
    const changed = await run('UPDATE admin_accounts SET ' + set + 'version=version+1, updatedAt=? WHERE id=? AND version=? AND ' + guard.clause,
      [...values, now(), id, row.version, ...guard.args]);
    if (!changed) throw stale();
    const auditTarget = action === 'edit' && isRole(data.role)
      ? row.username + ' · ' + (row.role !== data.role ? roleLabels[row.role] + ' → ' : '') + roleLabels[data.role] + rightsChange
      : row.username;
    return { ...meta, ...issued, auditTarget,
      elevation: promoting ? 'promote' as const : demoting ? 'demote' as const : undefined };
  }

  async function logout(token: string) {
    await run('DELETE FROM admin_sessions WHERE tokenHash=?', [tokenHash(token)]);
  }

  async function verifyPassword(token: string, password: unknown) {
    if (!passwordInput(password)) return false;
    const row = await get<Credentials>(`SELECT a.* FROM admin_accounts a JOIN admin_sessions s
      ON s.accountId=a.id AND s.version=a.version WHERE s.tokenHash=? AND s.expiresAt>? AND a.enabled=1 AND a.activationUntil IS NULL`,
      [tokenHash(token), now()]);
    if (!row || !timingSafeEqual(await derive(password, row.salt), Buffer.from(row.passwordHash, 'hex'))) return false;
    // A lock or revocation during scrypt must take effect before issuing an approval.
    return Boolean(await lookup(token));
  }

  async function changePassword(token: string, data: { password?: unknown; newPassword?: unknown }) {
    if (!passwordInput(data?.password)) throw invalid();
    if (!validPassword(data?.newPassword) || data.password === data.newPassword) throw passwordError();
    const row = await get<Credentials>(`SELECT a.* FROM admin_accounts a JOIN admin_sessions s
      ON s.accountId=a.id AND s.version=a.version WHERE s.tokenHash=? AND s.expiresAt>? AND a.enabled=1`, [tokenHash(token), now()]);
    if (!row || !timingSafeEqual(await derive(data.password, row.salt), Buffer.from(row.passwordHash, 'hex'))) {
      throw new AccountError(400, 'Mật khẩu hiện tại không đúng hoặc phiên đã kết thúc.');
    }
    const next = await credentials(data.newPassword);
    const at = now();
    const changed = await run(`UPDATE admin_accounts SET salt=?, passwordHash=?, updatedAt=?, version=version+1
      WHERE id=? AND version=? AND enabled=1 AND EXISTS (
        SELECT 1 FROM admin_sessions WHERE tokenHash=? AND accountId=? AND expiresAt>?)`,
      [next.salt, next.hash, at, row.id, row.version, tokenHash(token), row.id, at]);
    if (!changed) throw stale();
  }

  return { create, update, login, logout, list, lookup, changePassword, verifyPassword };
}
export type AdminAccountStore = ReturnType<typeof createAdminAccounts>;
