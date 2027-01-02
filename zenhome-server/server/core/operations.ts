import type { RequestHandler } from 'express';
import type { Database } from 'sqlite3';
import { parseLogQuery, readServerLog } from './serverLog';

export function serverLogHandler(database: () => Database): RequestHandler {
  return async (req, res) => {
    res.set('Cache-Control', 'private, no-store');
    const query = parseLogQuery(req.query);
    if (!query) return res.status(400).json({ success: false, error: 'Bộ lọc máy chủ không hợp lệ.' });
    try {
      const result = await readServerLog(database(), query);
      res.json({ success: true, ...result });
    } catch {
      res.status(503).json({ success: false, error: 'Chưa đọc được nhật ký máy chủ.' });
    }
  };
}

export function scheduleHealth(last: string | null | undefined, uptime: number, now: number) {
  if (!last) return uptime < 120 ? 'starting' : 'late';
  const at = Date.parse(last);
  return Number.isFinite(at) && at <= now + 5_000 && now - at <= 125_000 ? 'running' : 'late';
}

// Reuse a short, bounded read across open tabs. A timeout is reported as unavailable.
export function createStoreProbe(read: () => Promise<unknown>, now = Date.now, timeout = 4500) {
  let cached: { ok: boolean; at: number } | undefined;
  let pending: Promise<{ ok: boolean; at: number }> | undefined;
  return () => {
    if (pending) return pending;
    if (cached && now() - cached.at < (cached.ok ? 60_000 : 15_000)) return Promise.resolve(cached);
    let timer: NodeJS.Timeout;
    const deadline = new Promise<boolean>(resolve => { timer = setTimeout(() => resolve(false), timeout); });
    pending = Promise.race([Promise.resolve().then(read).then(() => true, () => false), deadline])
      .then(ok => (cached = { ok, at: now() }))
      .finally(() => { clearTimeout(timer); pending = undefined; });
    return pending;
  };
}
