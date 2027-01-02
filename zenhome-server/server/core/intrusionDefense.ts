import { createHmac, randomBytes } from 'node:crypto';
import type { Request, RequestHandler, Response } from 'express';
import type { ActivityAction, ActivityEvent } from './adminActivity';
import { isAccountOwner } from './adminAccounts';
import { describeActor } from './activityContext';

export const defensePolicy = {
  windowMs: 5 * 60_000, threshold: 10, remoteMs: 5 * 60_000, localMs: 30_000,
  weights: { decoy: 4, reserved: 4, login: 2, denied: 2, proof: 3 },
} as const;
type Signal = keyof typeof defensePolicy.weights;
type Scope = 'login' | 'session';
type Hit = { at: number; weight: number };
type Bucket = {
  scope: Scope; ref: string; hits: Hit[]; lastAt: number; until: number; suppressed: number;
  announced: Partial<Record<Signal, number>>;
};
const maxBuckets = 2048;
const maxEventsPerMinute = 120;
const protectedFiles = new Set(['/.env', '/.git/config', '/zenhome_backup.sqlite', '/api/v1/internal/zenhome-export.zip']);
const signIns = new Set(['/api/v1/admin-accounts/login', '/api/v1/auth/passkey/verify-authentication']);
const reasons: Record<Signal, ActivityAction> = {
  decoy: 'security.decoy', reserved: 'security.reserved', login: 'security.login',
  denied: 'security.denied', proof: 'security.proof',
};
const route = (req: Request) => req.originalUrl.split('?', 1)[0].toLowerCase().replace(/\/+$/, '');
const local = (ip: string) => ip === '::1' || ip === '127.0.0.1' || ip === '::ffff:127.0.0.1';
const caption = (scope: Scope, ref: string) => (scope === 'login' ? 'Nguồn ' : 'Phiên ') + ref;

// The monitor sees only route categories, status and an ephemeral reference. No submitted credentials,
// query strings, full request paths, user-agent strings, IP addresses or session tokens are retained.
export function createIntrusionDefense(deps: { record: (event: ActivityEvent) => Promise<void>; now?: () => number }) {
  const now = deps.now ?? Date.now;
  const startedAt = now();
  const secret = randomBytes(32);
  const buckets = new Map<string, Bucket>();
  const counters = { traps: 0, restrictions: 0, stopped: 0, released: 0, suppressed: 0, capacityDrops: 0 };
  let budget = maxEventsPerMinute, budgetAt = startedAt, lastSweep = startedAt;
  function reference(scope: Scope, value: string) {
    const bytes = createHmac('sha256', secret).update(scope).update('\0').update(value).digest();
    // Fixed alphabet avoids turning numbers into phone-like labels in the journal.
    return Array.from(bytes.subarray(0, 12), n => String.fromCharCode(65 + (n & 15))).join('');
  }
  function current(ref: string, at: number) {
    const item = buckets.get(ref);
    if (item && (item.until ? item.until <= at : item.lastAt + defensePolicy.windowMs <= at)) {
      buckets.delete(ref);
      return;
    }
    return item;
  }
  function announce(req: Request, entry: Bucket, action: ActivityAction, status: number) {
    const at = now();
    if (at >= budgetAt + 60_000) { budgetAt = at; budget = maxEventsPerMinute; }
    if (!budget) { counters.suppressed++; return; }
    budget--;
    const principal = entry.scope === 'session' ? req.user : undefined;
    const actor = describeActor(principal, req.get('user-agent'), caption(entry.scope, entry.ref));
    void deps.record({ action, status, actor, recordedAt: at, durationMs: 0 }).catch(() => { counters.suppressed++; });
  }
  function signal(req: Request, scope: Scope, ref: string, reason: Signal, status: number, onHost: boolean) {
    const at = now();
    if (reason === 'decoy' || reason === 'reserved') counters.traps++;
    let entry = current(ref, at);
    if (!entry) {
      if (buckets.size >= maxBuckets) {
        // Keep existing holds, even when a large number of distinct sources arrives.
        if (at - lastSweep >= 10_000) {
          lastSweep = at;
          for (const key of buckets.keys()) current(key, at);
        }
        if (buckets.size >= maxBuckets) { counters.capacityDrops++; return; }
      }
      entry = { scope, ref, hits: [], lastAt: at, until: 0, suppressed: 0, announced: {} };
      buckets.set(ref, entry);
    }
    if (entry.until) return;
    entry.lastAt = at;
    entry.hits = entry.hits.filter(hit => hit.at > at - defensePolicy.windowMs);
    entry.hits.push({ at, weight: defensePolicy.weights[reason] });
    const score = entry.hits.reduce((sum, hit) => sum + hit.weight, 0);
    // A typo or a single permission denial does not become an incident.
    if (reason === 'decoy' || reason === 'reserved' || score >= 6) {
      const last = entry.announced[reason];
      if (last === undefined || at - last >= 60_000) {
        entry.announced[reason] = at;
        announce(req, entry, reasons[reason], status);
      } else counters.suppressed++;
    }
    if (score >= defensePolicy.threshold) {
      entry.until = at + (scope === 'login' && onHost ? defensePolicy.localMs : defensePolicy.remoteMs);
      counters.restrictions++;
      announce(req, entry, scope === 'login' ? 'security.holdLogin' : 'security.holdSession', 429);
    }
  }
  function reject(res: Response, entry: Bucket) {
    counters.stopped++;
    entry.suppressed++;
    res.locals.skipActivity = true;
    const seconds = Math.max(1, Math.ceil((entry.until - now()) / 1000));
    res.set('Cache-Control', 'private, no-store').set('Retry-After', String(seconds)).status(429)
      .json({ success: false, code: 'TEMPORARILY_LIMITED', error: 'Tạm giới hạn yêu cầu. Hãy thử lại sau ' + seconds + ' giây.' });
  }

  // Install before all parsers and static file handling. A decoy is never routed to storage or a login handler.
  const traps: RequestHandler = (req, res, next) => {
    if (!protectedFiles.has(route(req))) { next(); return; }
    if (req.method !== 'OPTIONS') {
      const ip = req.ip || req.socket.remoteAddress || 'unknown';
      signal(req, 'login', reference('login', ip), 'decoy', 404, local(ip));
    }
    res.set('Cache-Control', 'no-store').status(404).end();
  };

  // Observe only admin sign-ins, explicit permission denials and invalid step-up proofs.
  // Expired sessions, normal 428 prompts, cancelled operations and unrelated app traffic are ignored.
  const observe: RequestHandler = (req, res, next) => {
    const path = route(req);
    const login = req.method === 'POST' && (signIns.has(path) ||
      (path === '/api/node-server/action' && req.body?.action === 'verify_admin'));
    if (login) {
      const ip = req.ip || req.socket.remoteAddress || 'unknown';
      const ref = reference('login', ip);
      const held = current(ref, now());
      if (held?.until) { reject(res, held); return; }
      const reserved = path === '/api/v1/admin-accounts/login' && typeof req.body?.username === 'string'
        && ['root', 'system'].includes(req.body.username.trim().toLowerCase());
      res.once('finish', () => {
        if ([401, 403].includes(res.statusCode) ||
            (path === '/api/v1/auth/passkey/verify-authentication' && res.statusCode === 400)) {
          signal(req, 'login', ref, reserved ? 'reserved' : 'login', res.statusCode, local(ip));
        }
      });
    } else {
      res.once('finish', () => {
        if (!req.authToken || req.user?.role !== 'admin' || res.locals.defenseStopped) return;
        const proof = path === '/api/v1/auth/confirm' || !!req.get('X-ZenHome-Approval');
        if (res.statusCode !== 403 && !(proof && res.statusCode === 429)) return;
        signal(req, 'session', reference('session', req.authToken), proof ? 'proof' : 'denied', res.statusCode, false);
      });
    }
    next();
  };

  function restricted(token: string) {
    return Boolean(current(reference('session', token), now())?.until);
  }
  function stopSession(req: Request, res: Response) {
    if (!req.authToken || req.user?.role !== 'admin' || !buckets.size) return false;
    const path = route(req);
    if (path === '/api/v1/auth/logout' || path === '/api/v1/admin-accounts/me') return false;
    const entry = current(reference('session', req.authToken), now());
    if (!entry?.until) return false;
    res.locals.defenseStopped = true;
    reject(res, entry);
    return true;
  }
  function activeCount() {
    const at = now();
    let active = 0;
    for (const ref of buckets.keys()) if (current(ref, at)?.until) active++;
    return active;
  }
  function snapshot(user: Request['user']) {
    const at = now();
    const holds = [];
    for (const ref of buckets.keys()) {
      const item = current(ref, at);
      if (item?.until) holds.push({ ref, scope: item.scope, until: item.until, stopped: item.suppressed });
    }
    holds.sort((a, b) => a.until - b.until);
    return { asOf: at, startedAt, ...counters, canRelease: isAccountOwner(user), active: holds.length,
      holds: holds.slice(0, 50), policy: defensePolicy };
  }
  const release: RequestHandler = (req, res) => {
    res.set('Cache-Control', 'private, no-store');
    if (!isAccountOwner(req.user)) { res.sendStatus(403); return; }
    const { ref, until } = req.body ?? {};
    if (typeof ref !== 'string' || !/^[A-P]{12}$/.test(ref) || !Number.isSafeInteger(until)) {
      res.status(400).json({ success: false, error: 'Mã tham chiếu không hợp lệ.' }); return;
    }
    const item = current(ref, now());
    if (!item?.until || item.until !== until) {
      res.status(409).json({ success: false, error: 'Giới hạn đã hết hạn hoặc đã thay đổi. Hãy tải lại.' }); return;
    }
    res.locals.activityTarget = caption(item.scope, ref);
    buckets.delete(ref);
    counters.released++;
    res.json({ success: true });
  };
  return { traps, observe, restricted, stopSession, snapshot, activeCount, release };
}
