import type { Database } from 'sqlite3';

export const activityGroups = ['access', 'backup', 'release', 'support', 'system'] as const;
export const activityOutcomes = ['accepted', 'denied', 'error'] as const;
export const activityDays = [1, 7, 30] as const;
type Group = typeof activityGroups[number];
type Outcome = typeof activityOutcomes[number];

// Only server-defined action codes enter SQLite. Labels never contain request data.
const labels = {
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
}

export interface ActivityQuery {
  days: typeof activityDays[number];
  group?: Group;
  outcome?: Outcome;
  before?: number;
  limit: number;
}

function positiveInt(value: unknown) {
  if (typeof value !== 'string' || !/^[1-9]\d{0,15}$/.test(value)) return undefined;
  const n = Number(value);
  return Number.isSafeInteger(n) ? n : undefined;
}

export function parseActivityQuery(query: Record<string, unknown>): ActivityQuery | null {
  if (Object.keys(query).some(key => !['days', 'group', 'outcome', 'before', 'limit'].includes(key))) return null;
  const days = activityDays.find(value => value === positiveInt(query.days ?? '7'));
  const limit = positiveInt(query.limit ?? '25');
  const before = positiveInt(query.before);
  const group = activityGroups.find(value => value === query.group);
  const outcome = activityOutcomes.find(value => value === query.outcome);
  if (!days || !limit || limit > 100 || (query.before !== undefined && !before)
      || (query.group !== undefined && !group) || (query.outcome !== undefined && !outcome)) return null;
  return { days, limit, before, group, outcome };
}

const DAY = 86_400_000;
const schema = `
  CREATE TABLE IF NOT EXISTS admin_activity (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    recordedAt INTEGER NOT NULL,
    action TEXT NOT NULL,
    status INTEGER CHECK (status BETWEEN 100 AND 599),
    durationMs INTEGER NOT NULL CHECK (durationMs >= 0)
  );
  CREATE INDEX IF NOT EXISTS idx_activity_time ON admin_activity (recordedAt);
  CREATE TRIGGER IF NOT EXISTS prune_admin_activity AFTER INSERT ON admin_activity
  BEGIN
    DELETE FROM admin_activity WHERE id <= NEW.id - 10000;
    DELETE FROM admin_activity WHERE recordedAt < NEW.recordedAt - ${30 * DAY};
  END;
`;

// Initialization is lazy and shared across concurrent requests, including the first login.
const ready = new WeakMap<Database, Promise<void>>();
export function prepareActivity(db: Database): Promise<void> {
  let pending = ready.get(db);
  if (!pending) {
    pending = new Promise<void>((resolve, reject) => {
      db.exec(schema, err => err ? reject(err) : resolve());
    }).catch(err => {
      ready.delete(db);
      throw err;
    });
    ready.set(db, pending);
  }
  return pending;
}

export async function appendActivity(db: Database, event: ActivityEvent) {
  if (!Object.prototype.hasOwnProperty.call(labels, event.action)) throw new Error('Invalid admin action');
  await prepareActivity(db);
  await new Promise<void>((resolve, reject) => {
    db.run('INSERT INTO admin_activity (recordedAt, action, status, durationMs) VALUES (?, ?, ?, ?)',
      [event.recordedAt, event.action, event.status, event.durationMs], err => err ? reject(err) : resolve());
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

interface ActivityRow extends ActivityEvent {
  id: number;
  outcome: Outcome;
  total: number;
  accepted: number;
  denied: number;
  error: number;
}

export async function readActivity(db: Database, query: ActivityQuery, now = Date.now()) {
  await prepareActivity(db);
  // Count the whole time/group selection and load one page in the same SQLite snapshot.
  // The LEFT JOIN preserves counters even when no rows match the selected outcome.
  const rows = await new Promise<ActivityRow[]>((resolve, reject) => {
    db.all<ActivityRow>(`
      WITH scope AS (
        SELECT id, recordedAt, action, status, durationMs, CASE
          WHEN status BETWEEN 200 AND 299 THEN 'accepted'
          WHEN status IN (401, 403, 429) THEN 'denied'
          ELSE 'error' END AS outcome
        FROM admin_activity WHERE recordedAt BETWEEN ? AND ? AND action LIKE ?
      ), totals AS (
        SELECT COUNT(*) AS total, COUNT(CASE WHEN outcome = 'accepted' THEN 1 END) AS accepted,
          COUNT(CASE WHEN outcome = 'denied' THEN 1 END) AS denied,
          COUNT(CASE WHEN outcome = 'error' THEN 1 END) AS error FROM scope
      ), page AS (
        SELECT * FROM scope WHERE (? IS NULL OR outcome = ?) AND (? IS NULL OR id < ?)
        ORDER BY id DESC LIMIT ?
      )
      SELECT totals.*, page.* FROM totals LEFT JOIN page ON 1 = 1 ORDER BY page.id DESC
    `, [now - query.days * DAY, now, query.group ? query.group + '.%' : '%',
      query.outcome ?? null, query.outcome ?? null, query.before ?? null, query.before ?? null,
      query.limit + 1], (err, result) => err ? reject(err) : resolve(result));
  });
  const { total, accepted, denied, error } = rows[0];
  const items = rows.slice(0, query.limit).filter(row => row.id !== null).map(row => ({
    id: row.id, recordedAt: row.recordedAt, status: row.status, outcome: row.outcome, durationMs: row.durationMs,
    label: Object.prototype.hasOwnProperty.call(labels, row.action) ? labels[row.action] : 'Thao tác quản trị',
  }));
  return {
    asOf: now, counts: { total, accepted, denied, error }, items,
    nextBefore: rows.length > query.limit ? items[items.length - 1].id : null,
  };
}
