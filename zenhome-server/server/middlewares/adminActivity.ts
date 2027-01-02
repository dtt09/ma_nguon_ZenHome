import type { Request, RequestHandler } from 'express';
import type { Database } from 'sqlite3';
import { describeActor } from '../core/activityContext';
import { getDb } from '../core/database';
import {
  alertTotals, appendActivity, parseActivityQuery, readActivity, type ActivityAction, type ActivityEvent,
} from '../core/adminActivity';

type ActionSelector = ActivityAction | ((req: Request) => ActivityAction | undefined);

export function systemAction(req: Request): ActivityAction | undefined {
  switch (req.body?.action) {
    case 'clean_junk': return 'system.cleanup';
    case 'restart_server': return 'system.restart';
    case 'test_command': return 'system.command';
  }
}

export function legacyAction(req: Request): ActivityAction | undefined {
  switch (req.body?.action) {
    case 'verify_admin': return 'access.login';
    case 'clear_logs': return 'system.clear';
    default: return systemAction(req);
  }
}

export function commandAction(value: unknown): ActivityAction {
  return value === '1' || value === true ? 'device.on' : value === '0' || value === false ? 'device.off' : 'device.command';
}

export function membershipAction(req: Request): ActivityAction {
  switch (req.body?.action) {
    case 'invite': return 'home.invite';
    case 'cancel': return 'home.cancel';
    case 'remove': return 'home.remove';
    case 'accept': return 'home.accept';
    case 'reject': return 'home.reject';
    case 'leave': return 'home.leave';
    default: return 'home.membership';
  }
}

export function bulkAction(req: Request): ActivityAction {
  switch (req.body?.action) {
    case 'all_on': case 'room_on': return 'device.bulkOn';
    case 'all_off': case 'room_off': return 'device.bulkOff';
    default: return 'device.bulk';
  }
}

export function createAdminActivity(database: () => Database) {
  let pending = 0;
  let missed = 0;
  let lastWarning = 0;

  function markMissed() {
    missed++;
    if (Date.now() - lastWarning >= 60_000) {
      lastWarning = Date.now();
      console.warn('[ADMIN ACTIVITY] Không thể lưu một số sự kiện. Kiểm tra SQLite trên máy chủ.');
    }
  }

  // Never hold up an admin response or build an unlimited backlog on a busy disk.
  async function record(event: ActivityEvent) {
    if (pending >= 128) return markMissed();
    pending++;
    try {
      await appendActivity(database(), event);
    } catch {
      markMissed();
    } finally {
      pending--;
    }
  }

  function observe(select: ActionSelector): RequestHandler {
    return (req, res, next) => {
      const action = typeof select === 'function' ? select(req) : select;
      if (action && req.method !== 'HEAD') {
        res.locals.activityObserved = true;
        const started = performance.now();
        const complete = () => {
          res.off('finish', complete);
          res.off('close', complete);
          if (res.locals.skipActivity) return;
          void record({
            action, recordedAt: Date.now(), status: res.writableFinished ? res.statusCode : null,
            durationMs: Math.round(performance.now() - started),
            actor: describeActor(req.user, req.get('user-agent'), res.locals.activityTarget, req.get('x-zenhome-client')),
          });
        };
        res.once('finish', complete);
        res.once('close', complete);
      }
      next();
    };
  }

  const list: RequestHandler = async (req, res) => {
    res.set('Cache-Control', 'private, no-store');
    const input = req.method === 'POST' ? req.body : req.query;
    const query = input && typeof input === 'object' && !Array.isArray(input) ? parseActivityQuery(input) : null;
    if (!query) {
      res.status(400).json({ success: false, error: 'Bộ lọc nhật ký không hợp lệ.' });
      return;
    }
    try {
      const page = await readActivity(database(), query);
      res.json({ success: true, ...page, missed });
    } catch {
      res.status(503).json({ success: false, error: 'Chưa thể đọc nhật ký quản trị.' });
    }
  };
  const totals: RequestHandler = async (req, res) => {
    res.set('Cache-Control', 'private, no-store');
    const query = parseActivityQuery(req.query);
    if (!query || Object.keys(req.query).some(key => key !== 'days')) return res.sendStatus(400);
    try {
      const now = Date.now();
      res.json({ success: true, asOf: now, ...await alertTotals(database(), query.days, now) });
    } catch {
      res.status(503).json({ success: false, error: 'Chưa đọc được số cảnh báo.' });
    }
  };
  return { observe, list, record, totals };
}

export const adminActivity = createAdminActivity(getDb);
export const observeActivity = adminActivity.observe;
