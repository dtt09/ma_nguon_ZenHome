import type { Database } from 'sqlite3';

export const logLevels = ['info', 'success', 'warn', 'error'] as const;
type Level = typeof logLevels[number];
export type LogQuery = { days: 1 | 7 | 30; level?: Level | 'attention'; before?: number; limit: number };

export function parseLogQuery(query: Record<string, unknown>): LogQuery | null {
  if (Object.keys(query).some(key => !['days', 'before', 'limit', 'level'].includes(key))) return null;
  const int = (v: unknown) => typeof v === 'string' && /^[1-9]\d{0,15}$/.test(v) && Number.isSafeInteger(Number(v)) ? Number(v) : undefined;
  const days = int(query.days ?? '7'), before = int(query.before), limit = int(query.limit ?? '25');
  const level = query.level === 'attention' ? 'attention' : logLevels.find(name => name === query.level);
  if ((days !== 1 && days !== 7 && days !== 30) || !limit || limit > 100 ||
      (query.before !== undefined && !before) || (query.level !== undefined && !level)) return null;
  return { days, before, limit, level };
}

// Also apply at read time, since rows may predate the current log policy.
export function redactLog(value: unknown, length = 800) {
  if (typeof value !== 'string') return '';
  const text = value.slice(0, 8192);
  if (/-----BEGIN [^-]*PRIVATE KEY-----|-----END [^-]*PRIVATE KEY-----|ZHENC1:|["']?private_key(?:_id)?["']?\s*[:=]/i.test(text)) {
    return '[Đã ẩn dữ liệu bảo mật]';
  }
  return text
    .replace(/[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u202a-\u202e\u2066-\u2069]/g, ' ')
    .replace(/\b(?:Bearer|Basic)\s+\S+/gi, '[Đã ẩn xác thực]')
    .replace(/(?:https?|mqtts?|wss?):\/\/[^\s]+/gi, '[địa chỉ dịch vụ]')
    .replace(/(?:["']?[\w-]*(?:pass(?:word|wd)?|secret|token|credential|authorization|cookie|api[-_]?key|private[-_]?key|jwt|otp|ssid|session[-_]?id|signature|nonce)["']?\s*[:=]\s*).*/gi, '[Đã ẩn thông tin riêng]')
    .replace(/[^\s@<>"']+@[^\s@<>"']+/g, '[email]')
    .replace(/\b(?:\d{1,3}\.){3}\d{1,3}\b/g, '[IP]')
    .replace(/\b(?:[0-9a-f]{2}[:-]){5}[0-9a-f]{2}\b|\b[0-9a-f]{12}\b/gi, '[máy]')
    .replace(/(?:\+?84|0)(?:[ .-]?\d){9,10}\b/g, '[điện thoại]')
    .replace(/[A-Za-z0-9_-]{24,}(?:\.[A-Za-z0-9_-]+)*/g, '[đã ẩn]')
    .replace(/\s+/g, ' ').trim().slice(0, length);
}

export function publicTag(value: unknown) {
  if (typeof value !== 'string') return 'SERVER';
  const tag = value.trim().replace(/^\[|\]$/g, '');
  return /^[\p{L}\p{M}\d _.-]{1,32}$/u.test(tag) && redactLog(tag) === tag ? tag : 'SERVER';
}

type ServerRow = { id: number; recordedAt: number; tag: string; message: string; level: Level };
type Counts = Record<Level | 'total', number>;

export async function readServerLog(db: Database, query: LogQuery, now = Date.now()) {
  const rows = await new Promise<(ServerRow & Counts)[]>((resolve, reject) => {
    db.all<ServerRow & Counts>(`
      WITH scope AS (
        SELECT rowid AS id, createdAt AS recordedAt, level
        FROM server_logs WHERE createdAt BETWEEN ? AND ? AND level IN ('info','success','warn','error')
      ), totals AS (
        SELECT COUNT(*) AS total, COUNT(CASE WHEN level = 'info' THEN 1 END) AS info,
          COUNT(CASE WHEN level = 'success' THEN 1 END) AS success,
          COUNT(CASE WHEN level = 'warn' THEN 1 END) AS warn,
          COUNT(CASE WHEN level = 'error' THEN 1 END) AS error FROM scope
      ), page AS (
        SELECT * FROM scope WHERE (? IS NULL OR level = ? OR (? = 'attention' AND level IN ('warn','error')))
          AND (? IS NULL OR id < ?) ORDER BY id DESC LIMIT ?
      )
      SELECT totals.*, page.*, logs.tag, logs.message FROM totals LEFT JOIN page ON 1 = 1
      LEFT JOIN server_logs logs ON logs.rowid = page.id ORDER BY page.id DESC
    `, [now - query.days * 86_400_000, now, query.level ?? null, query.level ?? null, query.level ?? null,
      query.before ?? null, query.before ?? null, query.limit + 1], (err, result) => err ? reject(err) : resolve(result));
  });
  const { total, info, success, warn, error } = rows[0];
  const items = rows.slice(0, query.limit).filter(row => row.id !== null).map(row => ({
    id: row.id, recordedAt: row.recordedAt, level: row.level, tag: publicTag(row.tag),
    message: redactLog(row.message) || 'Không có nội dung hiển thị',
  }));
  return {
    asOf: now, counts: { total, info, success, warn, error }, items,
    nextBefore: rows.length > query.limit ? items[items.length - 1].id : null,
  };
}
