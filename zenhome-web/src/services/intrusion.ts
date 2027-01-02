import { adminFetch } from './adminFetch';

export type TemporaryHold = { ref: string; scope: 'login' | 'session'; until: number; stopped: number };
export type DefenseStatus = {
  asOf: number; startedAt: number; traps: number; restrictions: number; stopped: number; released: number;
  active: number; suppressed: number; capacityDrops: number; canRelease: boolean; holds: TemporaryHold[];
  policy: { threshold: number; windowMs: number; localMs: number; remoteMs: number;
    weights: { decoy: number; login: number; proof: number } };
};

const number = (v: number) => Number.isSafeInteger(v) && v >= 0 && v <= 8.64e15;
export function parseDefense(value: DefenseStatus): DefenseStatus | undefined {
  if (!value || !value.policy?.weights || ![value.policy.weights.decoy, value.policy.weights.login, value.policy.weights.proof, value.asOf, value.startedAt, value.traps, value.restrictions, value.stopped,
    value.released, value.active, value.suppressed, value.capacityDrops, value.policy.threshold, value.policy.windowMs,
    value.policy.localMs, value.policy.remoteMs].every(number) || value.startedAt > value.asOf
    || typeof value.canRelease !== 'boolean' || !Array.isArray(value.holds) || value.holds.length !== Math.min(50, value.active)
    || value.holds.some(h => !h || typeof h.ref !== 'string' || !/^[A-P]{12}$/.test(h.ref) ||
      !['login', 'session'].includes(h.scope) || !number(h.until) || h.until <= value.asOf || !number(h.stopped))) return;
  return value;
}

export async function releaseHold(token: string, item: TemporaryHold) {
  const result = await adminFetch('/api/v1/system/intrusion/release', {
    method: 'POST', headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'application/json' },
    body: JSON.stringify({ ref: item.ref, until: item.until }),
  });
  const body = await result.json().catch(() => null);
  if (result.status === 401) return 'expired';
  if (result.status === 409) return 'changed';
  if (result.status === 428) return 'cancelled';
  if (!result.ok || body?.success !== true) throw new Error('release failed');
  return 'released';
}
