import { createHash, randomBytes } from 'node:crypto';
import type { Request, RequestHandler } from 'express';
import { describeActor, displayLabel } from './activityContext';
import { isAccountOwner, managesAccounts, roleLabels, sessionRef, teamRoles } from './adminAccounts';
import type { ActivityAction, ActivityEvent } from './adminActivity';

export const READ_WINDOW_MS = 5 * 60_000;
export const CHALLENGE_MS = 120_000;
export const APPROVAL_MS = 45_000;
type Mode = 'account' | 'master' | 'passkey';
type Scope = 'read' | 'once';
type Requirement = { scope: Scope; title: string; detail?: string; query?: ActivityAction };
type Challenge = Requirement & {
  owner: string; action: string; mode: Mode; expiresAt: number; attempts: number; verifying: boolean;
};
type Approval = { owner: string; action: string; expiresAt: number };
const random = () => randomBytes(32).toString('base64url');
const digest = (data: string) => createHash('sha256').update(data).digest('hex');
const requestKey = (req: Request) => digest(JSON.stringify([req.method, req.originalUrl, req.body ?? null]));
const normalizedPath = (req: Request) => req.originalUrl.split('?', 1)[0].toLowerCase().replace(/\/+$/, '');
const one = (title: string): Requirement => ({ scope: 'once', title });
const read = (query: ActivityAction): Requirement => ({ scope: 'read', title: 'Đọc dữ liệu quản trị', query });

// The store checks the displayed login against the same account version before applying a change.
function accountChange(req: Request, title: string, creating = false): Requirement {
  const login = displayLabel(creating ? req.body?.username : req.body?.expectedUsername).toLowerCase();
  if (!/^[a-z][a-z0-9._-]{2,22}$/.test(login)) return one(title);
  const details = [login];
  const role = teamRoles.find(r => req.body?.role === r);
  if (role && (creating || req.body?.operation === 'edit')) {
    details.push(roleLabels[role]);
    if (req.body?.canManageAdmins === true) details.push('Admin cấp cao');
    else if (!creating && req.body?.canManageAdmins === false) details.push('Admin thường');
    if (Array.isArray(req.body?.permissions)) details.push(req.body.permissions.length + ' quyền tùy chọn');
  }
  if (req.body?.operation === 'revokeSession' && typeof req.body?.sessionId === 'string'
      && /^[a-f0-9]{8}-/.test(req.body.sessionId)) details.push('Phiên #' + sessionRef(req.body.sessionId));
  return { ...one(title), detail: details.join(' · ') };
}

export function requirement(req: Request): Requirement | null {
  const path = normalizedPath(req);
  const method = req.method;
  if (method === 'POST') {
    if (['/api/v1/auth/confirm', '/api/v1/auth/logout', '/api/v1/admin-accounts/password'].includes(path)) return null;
    if (path === '/api/node-server/action' && ['verify_admin', 'check_auth'].includes(req.body?.action)) return null;
    if (path === '/api/v1/system/admin-activity/search') return read('query.activity');
    if (path === '/api/backup-server/proxy-ping') return read('query.system');
  }
  if (method === 'GET' || method === 'HEAD') {
    if (['/api/v1/admin-accounts/me', '/api/v1/system/operations-health', '/api/v1/system/activity-alerts'].includes(path)) return null;
    if (path.includes('/download/')) return one('Tải bản sao lưu chứa dữ liệu người dùng');
    if (path.includes('/generate-registration-options')) return read('query.passkeys');
    if (path.includes('/passkey/')) return read('query.passkeys');
    if (path.endsWith('/admin-accounts/reports')) return read('query.reports');
    if (path.endsWith('/admin-accounts')) return read('query.admins');
    if (path.includes('/admin-activity')) return read('query.activity');
    if (path.includes('/logs') || path.endsWith('/server-logs')) return read('query.logs');
    if (path.includes('/device-states') || path.includes('/users') || path.includes('/dashboard-sync')) return read('query.cloud');
    if (path.includes('/backup/') || path.includes('/backup-server/')) return read('query.backup');
    return read('query.system');
  }
  if (path === '/api/v1/system/intrusion/release') {
    const ref = req.body?.ref;
    return { ...one('Gỡ giới hạn truy cập'), ...(typeof ref === 'string' && /^[A-P]{12}$/.test(ref) && { detail: 'Mã ' + ref }) };
  }
  if (path.startsWith('/api/v1/admin-accounts/reports/')) return one('Cập nhật trạng thái phản hồi');
  if (path === '/api/v1/admin-accounts') return accountChange(req, 'Tạo tài khoản quản trị', true);
  if (path.startsWith('/api/v1/admin-accounts/')) {
    switch (req.body?.operation) {
      case 'lock': return accountChange(req, 'Khóa tài khoản quản trị');
      case 'unlock': return accountChange(req, 'Mở khóa tài khoản quản trị');
      case 'edit': return accountChange(req, 'Thay đổi thông tin hoặc quyền quản trị');
      case 'reset': return accountChange(req, 'Cấp lại mã kích hoạt quản trị');
      case 'revokeSession': return accountChange(req, 'Thu hồi phiên quản trị');
      case 'revokeAll': return accountChange(req, 'Thu hồi tất cả phiên của tài khoản');
      default: return one('Quản lý tài khoản admin');
    }
  }
  if (path.includes('/passkey/')) return one('Thay đổi khóa đăng nhập Passkey');
  if (path.includes('/restore/')) return one('Khôi phục dữ liệu Firestore');
  if (path.endsWith('/delete-request')) return one('Xóa tài khoản người dùng');
  if (path.endsWith('/trigger-backup') || path.endsWith('/backup/trigger')) return one('Tạo bản sao lưu Firestore');
  if (path.includes('/ota/') || path.endsWith('/app-version')) return one('Cập nhật phần mềm hoặc firmware');
  if (path.endsWith('/action')) {
    switch (req.body?.action) {
      case 'restart_server': return one('Khởi động lại máy chủ');
      case 'clear_logs': return one('Xóa log trên màn hình');
      case 'clean_junk': return one('Dọn dẹp tài khoản');
      case 'test_command': return one('Gửi lệnh đến thiết bị');
    }
  }
  return one(method === 'DELETE' ? 'Xóa dữ liệu quản trị' : 'Thay đổi dữ liệu hoặc thiết bị');
}

export type Verification = (req: Request, mode: Mode, challenge: string) => Promise<boolean>;
export function createStepUp(deps: {
  verify: Verification;
  record: (event: ActivityEvent) => Promise<void>;
  rpId: (req: Request) => string;
  now?: () => number;
}) {
  const now = deps.now ?? Date.now;
  const challenges = new Map<string, Challenge>();
  const approvals = new Map<string, Approval>();
  const fresh = new Map<string, number>();
  const sampled = new Map<string, number>();
  function prune<T>(map: Map<string, T>, expiry: (value: T) => number, limit: number) {
    const at = now();
    for (const [key, entry] of map) if (expiry(entry) <= at) map.delete(key);
    while (map.size >= limit) map.delete(map.keys().next().value!);
  }
  function validForRead(token: string, authenticatedAt?: number) {
    const at = now();
    return Boolean((authenticatedAt && authenticatedAt <= at && authenticatedAt + READ_WINDOW_MS > at)
      || (fresh.get(digest(token)) ?? 0) > at);
  }
  function forget(token: string) {
    const owner = digest(token);
    fresh.delete(owner);
    for (const [key, v] of challenges) if (v.owner === owner) challenges.delete(key);
    for (const [key, v] of approvals) if (v.owner === owner) approvals.delete(key);
  }
  function issuedFor(req: Request): Mode {
    return req.user?.team ? 'account' : req.user?.authMethod === 'passkey' ? 'passkey' : 'master';
  }
  function flag(req: Request, action: ActivityAction, status: number, target?: string) {
    void deps.record({ action, status, recordedAt: now(), durationMs: 0,
      actor: describeActor(req.user, req.get('user-agent'), target) });
  }
  const guard: RequestHandler = (req, res, next) => {
    if (req.user?.role !== 'admin' || res.locals.adminConfirmed) { next(); return; }
    if (!req.authToken) { res.sendStatus(401); return; }
    res.set('Cache-Control', 'private, no-store');
    const path = normalizedPath(req);
    if (path === '/api/v1/system/intrusion/release' && !isAccountOwner(req.user)) {
      res.status(403).json({ success: false, error: 'Chỉ chủ hệ thống được gỡ giới hạn truy cập.' });
      return;
    }
    if ((path === '/api/v1/admin-accounts' || /^\/api\/v1\/admin-accounts\/[0-9a-f-]{36}$/.test(path))
        && (!managesAccounts(req.user) || (req.user.team && req.body?.canManageAdmins === true))) {
      flag(req, 'team.denied', 403);
      res.status(403).json({ success: false, error: 'Bạn chưa được cấp quyền quản lý tài khoản này.' });
      return;
    }
    const rule = requirement(req);
    if (!rule) { next(); return; }
    const owner = digest(req.authToken);
    const allow = () => {
      res.locals.adminConfirmed = true;
      if (rule.query && !res.locals.activityObserved) {
        const query = rule.query;
        const key = owner + ':' + query;
        // Polling is summarized once per authorization window. Explicit cloud refreshes are always recorded.
        if ((sampled.get(key) ?? 0) <= now() || req.query.force === 'true') {
          prune(sampled, v => v, 4096);
          sampled.set(key, now() + READ_WINDOW_MS);
          res.once('finish', () => flag(req, query, res.statusCode));
        }
      }
      next();
    };
    if (rule.scope === 'read' && validForRead(req.authToken, req.user.authenticatedAt)) { allow(); return; }
    const action = requestKey(req);
    const supplied = req.get('X-ZenHome-Approval');
    if (supplied) {
      const key = digest(supplied);
      const approved = approvals.get(key);
      if (approved && approved.owner === owner) {
        approvals.delete(key);
        if (approved.action === action && approved.expiresAt > now()) { allow(); return; }
      }
      flag(req, 'access.invalidApproval', 403, rule.title);
      res.locals.skipActivity = true;
      res.status(403).json({ success: false, error: 'Xác nhận đã hết hạn, đã dùng hoặc không khớp thao tác. Vui lòng thử lại.' });
      return;
    }
    // The first response is a prompt, not an executed or failed operation.
    res.locals.skipActivity = true;
    prune(challenges, v => v.expiresAt, 512);
    const id = random(), mode = issuedFor(req);
    const expiresAt = now() + CHALLENGE_MS;
    challenges.set(id, { ...rule, owner, action, mode, expiresAt, attempts: 0, verifying: false });
    res.status(428).json({
      success: false, code: 'REAUTH_REQUIRED', challenge: id, mode, scope: rule.scope, expiresAt, title: rule.title, detail: rule.detail,
      ...(mode === 'passkey' && { options: { challenge: id, rpId: deps.rpId(req), timeout: 90_000, userVerification: 'required',
        allowCredentials: [{ type: 'public-key', id: req.user.passkeyId }] } }),
      error: 'Cần xác thực lại để tiếp tục.',
    });
  };
  const confirm: RequestHandler = async (req, res) => {
    res.set('Cache-Control', 'private, no-store');
    const id = req.body?.challenge;
    const entry = typeof id === 'string' && id.length === 43 ? challenges.get(id) : undefined;
    const owner = req.authToken && digest(req.authToken);
    const reject = (status: number, error: string) => { res.status(status).json({ success: false, error }); };
    if (!owner || !entry || entry.owner !== owner || entry.mode !== issuedFor(req)
        || entry.expiresAt <= now() || entry.verifying) {
      reject(409, 'Yêu cầu xác thực đã hết hạn hoặc không còn hiệu lực.'); return;
    }
    res.locals.activityTarget = entry.title;
    entry.verifying = true;
    let verified = false;
    try {
      verified = await deps.verify(req, entry.mode, id);
    } catch {
      reject(503, 'Chưa xác thực được. Vui lòng thử lại sau.'); return;
    } finally { entry.verifying = false; }
    if (entry.expiresAt <= now() || challenges.get(id) !== entry) {
      reject(409, 'Yêu cầu xác thực đã hết hạn.'); return;
    }
    if (!verified) {
      if (++entry.attempts >= 3) {
        challenges.delete(id);
        reject(429, 'Đã nhập sai 3 lần. Hãy thực hiện lại thao tác.'); return;
      }
      reject(403, 'Không xác thực được. Vui lòng kiểm tra lại.'); return;
    }
    challenges.delete(id);
    prune(fresh, v => v, 1024);
    fresh.set(owner, now() + READ_WINDOW_MS);
    if (entry.scope === 'read') {
      res.json({ success: true, scope: 'read', expiresAt: fresh.get(owner) });
      return;
    }
    prune(approvals, v => v.expiresAt, 512);
    const approval = random(), expiresAt = now() + APPROVAL_MS;
    approvals.set(digest(approval), { action: entry.action, owner, expiresAt });
    res.json({ success: true, scope: 'once', approval, expiresAt });
  };
  return { guard, confirm, forget, validForRead };
}
