import { adminFetch } from './adminFetch';
import { ActivityReadError, type ActivityFilter } from './adminActivity';

export const logLevels = { info: 'Thông tin', success: 'Thành công', warn: 'Cảnh báo', error: 'Lỗi' } as const;
export type Level = keyof typeof logLevels;
export interface LogFilter { days: ActivityFilter['days']; level?: Level | 'attention'; before?: number }
export interface ServerLogPage {
  items: { id: number; tag: string; recordedAt: number; message: string; level: Level }[];
  counts: Record<Level | 'total', number>;
  nextBefore: number | null;
  asOf: number;
}
export interface Health {
  asOf: number;
  mqtt: boolean;
  firestore: { ok: boolean; at: number };
  sessions: 'starting' | 'live' | 'unavailable';
  cron: 'starting' | 'running' | 'late';
  lastRun: string | null;
}

const invalid = () => new ActivityReadError('Định dạng nhật ký máy chủ không hợp lệ. Hãy tải lại.');
const int = (n: unknown): n is number => typeof n === 'number' && Number.isSafeInteger(n) && n >= 0;
const timestamp = (n: unknown) => int(n) && n <= 8.64e15;
const label = (s: unknown, max: number) => typeof s === 'string' && s.trim().length > 0 && s.length <= max;

async function request(suffix: string, token: string, signal: AbortSignal) {
  const response = await adminFetch('/api/v1/system/' + suffix, {
    headers: { Authorization: 'Bearer ' + token }, cache: 'no-store', redirect: 'error', signal,
  });
  if (!response.ok) throw new ActivityReadError(
    response.status === 403 ? 'Không có quyền xem nhật ký.' :
    response.status === 429 ? 'Đã kiểm tra nhiều lần. Vui lòng chờ một lát.' :
    'Không đọc được trạng thái hoặc nhật ký máy chủ.', response.status);
  return response.json().catch(() => null);
}

export function parseServerLogs(data: any, filter: LogFilter): ServerLogPage {
  const counts = data?.counts;
  if (data?.success !== true || !timestamp(data.asOf) || !int(counts?.total)
      || !int(counts.info) || !int(counts.success) || !int(counts.warn) || !int(counts.error)
      || counts.total !== counts.info + counts.success + counts.warn + counts.error
      || !Array.isArray(data.items) || data.items.length > 25 || data.items.length > counts.total) throw invalid();
  let previous = filter.before ?? Infinity;
  const items = data.items.map((item: any) => {
    if (!int(item?.id) || !item.id || item.id >= previous || !timestamp(item.recordedAt) || item.recordedAt > data.asOf ||
        !label(item.tag, 32) || !label(item.message, 800) || typeof item.level !== 'string' ||
        !Object.prototype.hasOwnProperty.call(logLevels, item.level) ||
        (filter.level === 'attention' ? !['warn', 'error'].includes(item.level) : filter.level && item.level !== filter.level)) throw invalid();
    previous = item.id;
    const { id, recordedAt, tag, message, level } = item;
    return { id, recordedAt, tag, message, level };
  });
  if (data.nextBefore !== null && (!items.length || data.nextBefore !== previous)) throw invalid();
  return { items, counts, nextBefore: data.nextBefore, asOf: data.asOf };
}

export async function readServerLogs(token: string, filter: LogFilter, signal: AbortSignal) {
  const params = new URLSearchParams({ days: String(filter.days), limit: '25' });
  if (filter.before) params.set('before', String(filter.before));
  if (filter.level) params.set('level', filter.level);
  return parseServerLogs(await request('server-logs?' + params, token, signal), filter);
}

export async function readHealth(token: string, signal: AbortSignal): Promise<Health> {
  const d = await request('operations-health', token, signal);
  if (d?.success !== true || !timestamp(d.asOf) || typeof d.mqtt !== 'boolean' ||
      !timestamp(d.firestore?.at) || typeof d.firestore.ok !== 'boolean' ||
      !['starting', 'live', 'unavailable'].includes(d.sessions) || !['starting', 'running', 'late'].includes(d.cron) ||
      (d.lastRun !== null && (typeof d.lastRun !== 'string' || !Number.isFinite(Date.parse(d.lastRun))))) throw invalid();
  return { asOf: d.asOf, mqtt: d.mqtt, firestore: { at: d.firestore.at, ok: d.firestore.ok },
    sessions: d.sessions, cron: d.cron, lastRun: d.lastRun };
}

export async function readAlertTotals(token: string, signal: AbortSignal, days: ActivityFilter['days'] = 1) {
  const d = await request('activity-alerts?days=' + days, token, signal);
  if (d?.success !== true || !timestamp(d.asOf) || !int(d.people) || !int(d.server)) throw invalid();
  return { people: d.people, server: d.server, total: d.people + d.server,
    ...(int(d.activeHolds) && { activeHolds: d.activeHolds as number }) };
}
