import { actorMethods, actorRoles, displayLabel, foldSearch, type ActivityActor, type ActivityRole } from './activityContext';
import type { Database } from 'sqlite3';

export const activityGroups = ['access', 'team', 'query', 'deployment', 'login', 'security', 'home', 'device', 'automation', 'backup', 'release', 'support', 'system', 'project'] as const;
export const activityOutcomes = ['accepted', 'denied', 'error'] as const;
export const activityDays = [1, 7, 30] as const;
type Group = typeof activityGroups[number];
type Outcome = typeof activityOutcomes[number];

// Only server-defined action codes enter SQLite. Labels never contain request data.
const labels = {
  'security.decoy': 'Truy cập đường dẫn bẫy',
  'security.reserved': 'Thử đăng nhập bằng tên dành riêng',
  'security.login': 'Nhiều lần đăng nhập không hợp lệ',
  'security.denied': 'Liên tục yêu cầu ngoài quyền được cấp',
  'security.proof': 'Nhiều lần xác nhận không hợp lệ',
  'security.holdLogin': 'Tạm giới hạn đăng nhập từ một nguồn',
  'security.holdSession': 'Tạm giới hạn một phiên quản trị',
  'security.release': 'Gỡ giới hạn truy cập',
  'access.confirm': 'Xác thực lại thao tác quản trị',
  'access.invalidApproval': 'Xác nhận không hợp lệ hoặc đã dùng',
  'query.admins': 'Xem tài khoản và phiên quản trị',
  'query.cloud': 'Truy vấn dữ liệu người dùng và thiết bị',
  'query.logs': 'Xem log máy chủ',
  'query.activity': 'Xem nhật ký quản trị',
  'query.reports': 'Truy vấn phản hồi hỗ trợ',
  'query.passkeys': 'Xem danh sách Passkey',
  'query.backup': 'Xem thông tin sao lưu',
  'query.system': 'Truy vấn trạng thái quản trị',
  'deployment.commit': 'Tạo commit trên nhánh chính',
  'deployment.push': 'Đẩy mã lên origin/main',
  'deployment.start': 'Khởi chạy máy chủ IoT',
  'deployment.stop': 'Dừng máy chủ IoT',
  'deployment.exit': 'Tiến trình máy chủ kết thúc',
  'team.login': 'Đăng nhập tài khoản admin',
  'team.activate': 'Kích hoạt tài khoản admin',
  'team.create': 'Tạo tài khoản admin',
  'team.createSenior': 'Tạo tài khoản admin cấp cao',
  'team.promote': 'Bổ nhiệm admin cấp cao',
  'team.demote': 'Thu hồi quyền admin cấp cao',
  'team.edit': 'Sửa tên hoặc quyền admin',
  'team.lock': 'Khóa tài khoản admin',
  'team.unlock': 'Mở khóa tài khoản admin',
  'team.reset': 'Cấp lại mã kích hoạt admin',
  'team.password': 'Đổi mật khẩu admin',
  'team.revokeSession': 'Thu hồi một phiên admin',
  'team.revokeAll': 'Thu hồi tất cả phiên admin',
  'team.denied': 'Truy cập ngoài quyền được cấp',
  'team.operation': 'Quản lý tài khoản admin',
  'access.memberLogout': 'Đăng xuất thành viên',
  'access.appLogin': 'Ứng dụng ghi nhận đăng nhập',
  'access.untrustedLogin': 'Đăng nhập trên máy chưa tin cậy',
  'access.sessionEnd': 'Phiên ứng dụng đã kết thúc',
  'access.sessionRevoked': 'Phiên ứng dụng đã bị thu hồi',
  'access.approveDevice': 'Đánh dấu máy tin cậy',
  'access.untrustDevice': 'Bỏ tin cậy máy đăng nhập',
  'home.invite': 'Mời thành viên vào nhà',
  'home.cancel': 'Hủy lời mời vào nhà',
  'home.remove': 'Gỡ thành viên khỏi nhà',
  'home.accept': 'Chấp nhận lời mời vào nhà',
  'home.reject': 'Từ chối lời mời vào nhà',
  'home.leave': 'Rời khỏi nhà',
  'home.membership': 'Thay đổi thành viên',
  'home.create': 'Tạo nhà phụ',
  'home.delete': 'Xóa nhà phụ',
  'home.update': 'Cập nhật hồ sơ hoặc cấu hình nhà',
  'device.add': 'Thêm thiết bị',
  'device.edit': 'Sửa thiết bị',
  'device.remove': 'Xóa thiết bị',
  'device.on': 'Gửi lệnh bật thiết bị',
  'device.off': 'Gửi lệnh tắt thiết bị',
  'device.command': 'Gửi lệnh điều khiển thiết bị',
  'device.bulkOn': 'Gửi lệnh bật hàng loạt',
  'device.bulkOff': 'Gửi lệnh tắt hàng loạt',
  'device.bulk': 'Điều khiển thiết bị hàng loạt',
  'device.enroll': 'Đăng ký Hub',
  'device.link': 'Liên kết Hub',
  'device.unlink': 'Hủy liên kết Hub',
  'device.reset': 'Đặt lại Hub',
  'device.notifyReset': 'Thông báo đặt lại Hub',
  'device.configure': 'Cập nhật cấu hình Hub',
  'device.ota': 'Yêu cầu cập nhật Hub',
  'device.cert': 'Cấp chứng chỉ Hub',
  'device.save': 'Lưu trạng thái thiết bị',
  'device.sync': 'Đồng bộ trạng thái thiết bị',
  'automation.sceneCreate': 'Tạo ngữ cảnh',
  'automation.sceneEdit': 'Sửa ngữ cảnh',
  'automation.sceneDelete': 'Xóa ngữ cảnh',
  'automation.sceneRun': 'Chạy ngữ cảnh',
  'automation.schedule': 'Đặt lịch tự động',
  'automation.unschedule': 'Xóa lịch tự động',
  'automation.timer': 'Đặt hẹn giờ',
  'automation.untimer': 'Hủy hẹn giờ',
  'automation.save': 'Lưu cấu hình tự động',
  'automation.remove': 'Xóa cấu hình tự động',
  'support.alertCreate': 'Tạo cảnh báo',
  'support.alertDelete': 'Xóa cảnh báo',
  'support.diagnose': 'Phân tích sự cố',
  'support.crashTest': 'Gửi thử báo cáo sự cố',
  'project.login': 'Đăng nhập quản trị dự án',
  'project.logout': 'Đăng xuất quản trị dự án',
  'project.profile': 'Đổi tên hồ sơ',
  'project.release': 'Cập nhật ghi chú phát hành',
  'project.report': 'Cập nhật trạng thái phản hồi',
  'project.alert': 'Xác nhận cảnh báo',
  'project.crash': 'Cập nhật trạng thái sự cố',
  'project.sync': 'Đồng bộ bản ghi sự cố',
  'project.disable': 'Thay đổi trạng thái tài khoản',
  'project.revoke': 'Thu hồi phiên đăng nhập',
  'project.operation': 'Thao tác quản trị dự án',
  'access.login': 'Đăng nhập bằng mã quản trị',
  'access.passkey': 'Đăng nhập bằng Passkey',
  'access.logout': 'Đăng xuất quản trị',
  'access.register': 'Thêm Passkey',
  'access.rename': 'Đổi tên Passkey',
  'access.remove': 'Gỡ Passkey',
  'access.deleteRequest': 'Yêu cầu xóa tài khoản',
  'backup.create': 'Tạo bản sao lưu',
  'backup.download': 'Tải bản sao lưu',
  'backup.preview': 'Kiểm tra bản sao lưu',
  'backup.restore': 'Khôi phục dữ liệu',
  'release.app': 'Cập nhật phiên bản ứng dụng',
  'release.upload': 'Tải firmware lên máy chủ',
  'release.deploy': 'Triển khai bản dựng ESP32',
  'release.publish': 'Phát hành firmware',
  'support.reportUpdate': 'Cập nhật phản hồi',
  'support.reportDelete': 'Xóa phản hồi',
  'support.crashUpdate': 'Đổi trạng thái sự cố',
  'support.crashDelete': 'Xóa sự cố',
  'support.batchResolve': 'Xử lý sự cố hàng loạt',
  'support.batchDelete': 'Xóa sự cố hàng loạt',
  'system.cleanup': 'Dọn tài khoản không sử dụng',
  'system.maintenance': 'Dọn dữ liệu vận hành cũ',
  'system.command': 'Gửi lệnh thử thiết bị',
  'system.clear': 'Xóa nhật ký màn hình',
  'system.restart': 'Yêu cầu khởi động lại máy chủ',
  'system.sync': 'Đồng bộ địa chỉ máy chủ',
} satisfies Record<`${Group}.${string}`, string>;

export type ActivityAction = keyof typeof labels;
export interface ActivityEvent {
  action: ActivityAction;
  recordedAt: number;
  status: number | null; // null means the connection closed before the response finished.
  durationMs: number;
  actor?: ActivityActor;
  importKey?: string; // release event deduplication, never sent to the client
  sessionKey?: string; // keyed digest for deduplication, never returned to clients.
}

export interface ActivityQuery {
  days: typeof activityDays[number];
  group?: Group;
  outcome?: Outcome;
  before?: number;
  limit: number;
  role?: ActivityRole;
  attention?: true;
  search?: string;
}

function positiveInt(value: unknown) {
  if (typeof value !== 'string' || !/^[1-9]\d{0,15}$/.test(value)) return undefined;
  const n = Number(value);
  return Number.isSafeInteger(n) ? n : undefined;
}

export function parseActivityQuery(query: Record<string, unknown>): ActivityQuery | null {
  if (Object.keys(query).some(key => !['days', 'group', 'outcome', 'before', 'limit', 'role', 'attention', 'search'].includes(key))) return null;
  const days = activityDays.find(value => value === positiveInt(query.days ?? '7'));
  const limit = positiveInt(query.limit ?? '25');
  const before = positiveInt(query.before);
  const group = activityGroups.find(value => value === query.group);
  const outcome = activityOutcomes.find(value => value === query.outcome);
  if (!days || !limit || limit > 100 || (query.before !== undefined && !before)
      || (query.group !== undefined && !group) || (query.outcome !== undefined && !outcome)) return null;
  const role = actorRoles.find(value => value === query.role);
  if ((query.role !== undefined && !role) || (query.attention !== undefined && query.attention !== '1')
      || (query.search !== undefined && (typeof query.search !== 'string' || query.search.length > 80))) return null;
  const search = typeof query.search === 'string' ? foldSearch(query.search) : '';
  return { days, limit, before, group, outcome, ...(role && { role }),
    ...(query.attention === '1' && { attention: true as const }), ...(search && { search }) };
}

const DAY = 86_400_000;
const schema = `
  CREATE TABLE IF NOT EXISTS admin_activity (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    recordedAt INTEGER NOT NULL,
    action TEXT NOT NULL,
    status INTEGER CHECK (status BETWEEN 100 AND 599),
    durationMs INTEGER NOT NULL CHECK (durationMs >= 0),
    actorName TEXT, actorRole TEXT, machine TEXT, method TEXT, target TEXT, sessionKey TEXT, searchText TEXT
  );
  CREATE INDEX IF NOT EXISTS idx_activity_time ON admin_activity (recordedAt);
  CREATE TRIGGER IF NOT EXISTS prune_admin_activity AFTER INSERT ON admin_activity
  BEGIN
    DELETE FROM admin_activity WHERE id <= NEW.id - 10000;
    DELETE FROM admin_activity WHERE recordedAt < NEW.recordedAt - ${30 * DAY};
  END;
`;


// Additive migration keeps the original IDs and timestamps intact on existing installs.
function execute(db: Database, sql: string) {
  return new Promise<void>((resolve, reject) => db.exec(sql, err => err ? reject(err) : resolve()));
}
async function migrate(db: Database) {
  await execute(db, schema);
  const columns = await new Promise<{ name: string }[]>((resolve, reject) =>
    db.all<{ name: string }>('PRAGMA table_info(admin_activity)', (err, rows) => err ? reject(err) : resolve(rows)));
  for (const name of ['actorName', 'actorRole', 'machine', 'method', 'target', 'sessionKey', 'searchText']) {
    if (!columns.some(col => col.name === name)) await execute(db, 'ALTER TABLE admin_activity ADD COLUMN ' + name + ' TEXT');
  }
  await execute(db, 'CREATE UNIQUE INDEX IF NOT EXISTS idx_activity_session ON admin_activity(sessionKey) WHERE sessionKey IS NOT NULL');
}

const ready = new WeakMap<Database, Promise<void>>();
export function prepareActivity(db: Database) {
  let pending = ready.get(db);
  if (!pending) {
    pending = migrate(db).catch(err => { ready.delete(db); throw err; });
    ready.set(db, pending);
  }
  return pending;
}

export const sensitiveActions: ActivityAction[] = [
  'security.release', 'security.holdLogin', 'security.holdSession',
  'access.deleteRequest', 'access.remove', 'access.untrustedLogin', 'access.untrustDevice', 'access.sessionRevoked',
  'home.remove', 'home.delete', 'device.reset', 'device.unlink', 'device.cert', 'backup.restore', 'backup.download',
  'release.publish', 'release.deploy', 'system.cleanup', 'system.maintenance', 'system.restart', 'system.clear',
  'project.disable', 'project.revoke',
  'team.create', 'team.createSenior', 'team.promote', 'team.demote', 'team.edit', 'team.lock', 'team.unlock', 'team.reset', 'team.revokeSession', 'team.revokeAll',
];
const sensitiveSql = sensitiveActions.map(action => "'" + action + "'").join(',');

export async function appendActivity(db: Database, event: ActivityEvent) {
  if (!Object.prototype.hasOwnProperty.call(labels, event.action)) throw new Error('Invalid admin action');
  const actor = event.actor;
  if (actor && (!actorRoles.includes(actor.role) || !actorMethods.includes(actor.method))) throw new Error('Invalid actor');
  const session = event.sessionKey ?? null;
  if (session !== null && (!/^[a-f0-9]{64}$/.test(session) || actor?.method !== 'session')) throw new Error('Invalid session digest');
  if (event.importKey !== undefined && (session || !/^[a-f0-9]{64}$/.test(event.importKey) ||
      !event.action.startsWith('deployment.') || (actor?.method !== 'git' && actor?.method !== 'runtime'))) {
    throw new Error('Invalid release reference');
  }
  const key = event.importKey ? 'release:' + event.importKey : session;
  const name = displayLabel(actor?.name) || null;
  const machine = displayLabel(actor?.machine) || null;
  const target = displayLabel(actor?.target) || null;
  const search = foldSearch([labels[event.action], name, machine, target].filter(Boolean).join(' '));
  await prepareActivity(db);
  // A repeated Firestore snapshot must not advance AUTOINCREMENT or evict a real event.
  await new Promise<void>((resolve, reject) => {
    db.run(`INSERT INTO admin_activity
        (recordedAt, action, status, durationMs, actorName, actorRole, machine, method, target, sessionKey, searchText)
      SELECT ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?
      WHERE ? IS NULL OR NOT EXISTS (SELECT 1 FROM admin_activity WHERE sessionKey = ?)`,
      [event.recordedAt, event.action, event.status, event.durationMs, name, actor?.role ?? null, machine,
        actor?.method ?? null, target, key, search, key, key], err => err ? reject(err) : resolve());
  });
}

// Also run during normal database maintenance, when there may be no new events.
export async function pruneActivity(db: Database, now = Date.now()) {
  await prepareActivity(db);
  await new Promise<void>((resolve, reject) => {
    db.run('DELETE FROM admin_activity WHERE recordedAt < ?', [now - 30 * DAY],
      err => err ? reject(err) : resolve());
  });
}

interface ActivityRow extends Omit<ActivityEvent, 'actor'> {
  id: number;
  actorName: string | null;
  actorRole: ActivityRole | null;
  method: ActivityActor['method'] | null;
  machine: string | null;
  target: string | null;
  outcome: Outcome;
  attention: number;
  total: number;
  accepted: number;
  denied: number;
  error: number;
}

export async function readActivity(db: Database, query: ActivityQuery, now = Date.now()) {
  await prepareActivity(db);
  // A last-login event can arrive late. Sort by actual time, breaking ties with the SQLite ID.
  const rows = await new Promise<ActivityRow[]>((resolve, reject) => {
    db.all<ActivityRow>(`
      WITH classified AS (
        SELECT id, recordedAt, action, status, durationMs, actorName, actorRole, machine, method, target, CASE
          WHEN status BETWEEN 200 AND 299 OR method = 'session' THEN 'accepted'
          WHEN status IN (401, 403, 429) OR (action IN ('security.decoy','security.login') AND status IN (400,404)) THEN 'denied'
          ELSE 'error' END AS outcome
        FROM admin_activity WHERE recordedAt BETWEEN ? AND ? AND
          (CASE WHEN ? = 'login' THEN action IN ('access.appLogin','access.untrustedLogin','access.login','access.passkey',
             'team.login','team.activate','project.login') ELSE action LIKE ? END)
          AND (? IS NULL OR COALESCE(actorRole, 'unknown') = ?)
          AND (? IS NULL OR instr(COALESCE(searchText, ''), ?) > 0)
      ), marked AS (
        SELECT *, CASE WHEN outcome <> 'accepted' OR action IN (${sensitiveSql}) THEN 1 ELSE 0 END AS attention
        FROM classified
      ), scope AS (
        SELECT * FROM marked WHERE ? = 0 OR attention = 1
      ), totals AS (
        SELECT COUNT(*) AS total, COUNT(CASE WHEN outcome = 'accepted' THEN 1 END) AS accepted,
          COUNT(CASE WHEN outcome = 'denied' THEN 1 END) AS denied,
          COUNT(CASE WHEN outcome = 'error' THEN 1 END) AS error FROM scope
      ), page AS (
        SELECT * FROM scope WHERE (? IS NULL OR outcome = ?) AND
          (? IS NULL OR (recordedAt, id) < (SELECT recordedAt, id FROM admin_activity WHERE id = ?))
        ORDER BY recordedAt DESC, id DESC LIMIT ?
      )
      SELECT totals.*, page.* FROM totals LEFT JOIN page ON 1 = 1 ORDER BY page.recordedAt DESC, page.id DESC
    `, [now - query.days * DAY, now, query.group ?? null, query.group ? query.group + '.%' : '%',
      query.role ?? null, query.role ?? null, query.search ?? null, query.search ?? null, query.attention ? 1 : 0,
      query.outcome ?? null, query.outcome ?? null, query.before ?? null, query.before ?? null,
      query.limit + 1], (err, result) => err ? reject(err) : resolve(result));
  });
  const { total, accepted, denied, error } = rows[0];
  const items = rows.slice(0, query.limit).filter(row => row.id !== null).map(row => ({
    id: row.id, recordedAt: row.recordedAt, status: row.status, outcome: row.outcome, durationMs: row.durationMs,
    label: Object.prototype.hasOwnProperty.call(labels, row.action) ? labels[row.action] : 'Thao tác quản trị',
    attention: Boolean(row.attention), role: row.actorRole ?? 'unknown', method: row.method ?? 'unknown',
    name: row.actorName || 'Chưa xác định', machine: row.machine || 'Không rõ máy', target: row.target || '',
  }));
  return {
    asOf: now, counts: { total, accepted, denied, error }, items,
    nextBefore: rows.length > query.limit ? items[items.length - 1].id : null,
  };
}

export async function alertTotals(db: Database, days: ActivityQuery['days'], now = Date.now()) {
  await prepareActivity(db);
  const since = now - days * DAY;
  return new Promise<{ people: number; server: number }>((resolve, reject) => {
    db.get<{ people: number; server: number }>(`SELECT
      (SELECT count(*) FROM admin_activity WHERE recordedAt BETWEEN ? AND ? AND
        (action IN (${sensitiveSql}) OR (COALESCE(method, '') <> 'session' AND
          (status IS NULL OR status NOT BETWEEN 200 AND 299)))) AS people,
      (SELECT count(*) FROM server_logs WHERE createdAt BETWEEN ? AND ? AND level IN ('warn','error')) AS server`,
      [since, now, since, now], (err, row) => err ? reject(err) : resolve(row));
  });
}
