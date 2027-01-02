import { adminFetch } from './adminFetch';
import { parseDefense, type DefenseStatus } from './intrusion';
export const activityGroups = {
  security: 'Chống xâm nhập',
  login: 'Lịch sử đăng nhập',
  deployment: 'Đẩy mã và chạy server',
  query: 'Truy vấn quản trị',
  access: 'Tài khoản và truy cập',
  team: 'Quản lý admin',
  home: 'Nhà và thành viên',
  device: 'Thiết bị và Hub',
  automation: 'Ngữ cảnh và lịch',
  project: 'Quản trị dự án',
  backup: 'Sao lưu và khôi phục',
  release: 'Phát hành',
  support: 'Phản hồi và sự cố',
  system: 'Vận hành máy chủ',
} as const;

export const roles = { admin: 'Quản trị viên', member: 'Thành viên', system: 'Hệ thống', unknown: 'Chưa xác định' } as const;
export const methods = {
  git: 'Git cục bộ', runtime: 'Tiến trình server', account: 'Admin riêng', firebase: 'Tài khoản Firebase', passkey: 'Passkey', shared: 'Mã chung', declared: 'Tên tự khai',
  session: 'Phiên ứng dụng', project: 'Quản trị dự án', unknown: 'Chưa xác định',
} as const;
export type Outcome = 'accepted' | 'denied' | 'error';
export interface ActivityFilter {
  days: 1 | 7 | 30;
  group?: keyof typeof activityGroups;
  outcome?: Outcome;
  before?: number;
  role?: keyof typeof roles;
  search?: string;
  attention?: boolean;
}

export interface ActivityItem {
  id: number;
  label: string;
  recordedAt: number;
  durationMs: number;
  status: number | null;
  outcome: Outcome;
  role?: keyof typeof roles;
  method?: keyof typeof methods;
  name?: string;
  machine?: string;
  target?: string;
  attention?: boolean;
}

export interface ActivityPage {
  items: ActivityItem[];
  counts: Record<Outcome | 'total', number>;
  nextBefore: number | null;
  missed: number;
  defense?: DefenseStatus;
  deployment?: { release: string; git: string; runtime: string; checkedAt: number };
  asOf: number;
}

export class ActivityReadError extends Error {
  constructor(message: string, readonly status?: number) {
    super(message);
  }
}

function count(value: unknown): value is number {
  return typeof value === 'number' && Number.isSafeInteger(value) && value >= 0;
}

function timestamp(value: unknown): value is number {
  return count(value) && value <= 8.64e15;
}

export function parseActivityPage(data: any, filter: ActivityFilter): ActivityPage {
  const invalid = () => new ActivityReadError('Máy chủ trả về nhật ký không hợp lệ. Hãy thử tải lại.');
  const counts = data?.counts;
  if (data?.success !== true || !timestamp(data.asOf) || !count(data.missed)
      || !count(counts?.total) || !count(counts.accepted) || !count(counts.denied) || !count(counts.error)
      || counts.accepted + counts.denied + counts.error !== counts.total
      || !Array.isArray(data.items) || data.items.length > 25 || data.items.length > counts[filter.outcome ?? 'total']) {
    throw invalid();
  }
  let previous = Infinity;
  let previousTime = Infinity;
  const items = data.items.map((item: any) => {
    if (!count(item?.id) || !item.id || item.id === filter.before || !timestamp(item.recordedAt)
        || item.recordedAt > previousTime || (item.recordedAt === previousTime && item.id >= previous)
        || item.recordedAt > data.asOf || !count(item.durationMs)
        || typeof item.label !== 'string' || !item.label.trim() || item.label.length > 150
        || (item.status !== null && (!count(item.status) || item.status < 100 || item.status > 599))
        || !['accepted', 'denied', 'error'].includes(item.outcome)
        || (filter.outcome && item.outcome !== filter.outcome)) throw invalid();
    previous = item.id;
    previousTime = item.recordedAt;
    const { id, label, recordedAt, status, durationMs, outcome, name, machine, role, method, target, attention } = item;
    const base = { id, label, recordedAt, status, durationMs, outcome };
    if (name === undefined && !filter.role && !filter.attention && !filter.search) return base;
    const short = (v: unknown) => typeof v === 'string' && v.length <= 132;
    if (!short(name) || !name.trim() || !short(machine) || !machine.trim() || !short(target)
        || typeof role !== 'string' || !Object.prototype.hasOwnProperty.call(roles, role)
        || typeof method !== 'string' || !Object.prototype.hasOwnProperty.call(methods, method)
        || typeof attention !== 'boolean' || (filter.role && role !== filter.role) || (filter.attention && !attention)) throw invalid();
    return { ...base, name, machine, role, method, target, attention };
  });
  if (data.nextBefore !== null && (!items.length || data.nextBefore !== previous)) throw invalid();
  const state = data.deployment;
  const deployment = state && typeof state.release === 'string' && /^[a-f0-9]{0,8}$/.test(state.release)
    && typeof state.git === 'string' && typeof state.runtime === 'string' && timestamp(state.checkedAt) ? state : undefined;
  const defense = filter.group === 'security' ? parseDefense(data.defense) : undefined;
  return { counts, items, nextBefore: data.nextBefore, missed: data.missed, asOf: data.asOf,
    ...(deployment && { deployment }), ...(defense && { defense }) };
}

export async function readAdminActivity(token: string, filter: ActivityFilter, signal: AbortSignal) {
  const query = new URLSearchParams({ days: String(filter.days), limit: '25' });
  if (filter.group) query.set('group', filter.group);
  if (filter.outcome) query.set('outcome', filter.outcome);
  if (filter.before) query.set('before', String(filter.before));
  if (filter.role) query.set('role', filter.role);
  if (filter.attention) query.set('attention', '1');
  // Avoid putting the name of a person or device into a URL.
  const response = filter.search ? await adminFetch('/api/v1/system/admin-activity/search', {
    method: 'POST', headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'application/json' },
    body: JSON.stringify({ ...Object.fromEntries(query), search: filter.search }),
    signal, cache: 'no-store', redirect: 'error',
  }) : await adminFetch('/api/v1/system/admin-activity?' + query, {
    headers: { Authorization: 'Bearer ' + token }, signal, cache: 'no-store', redirect: 'error',
  });
  if (!response.ok) {
    const messages: Record<number, string> = {
      401: 'Phiên quản trị đã hết hạn. Vui lòng đăng nhập lại.',
      403: 'Tài khoản chưa được phép xem nhật ký quản trị.',
      404: 'Máy chủ chưa hỗ trợ nhật ký quản trị. Hãy kiểm tra phiên bản đang chạy.',
      429: 'Có quá nhiều yêu cầu. Vui lòng thử lại sau.',
      503: 'Máy chủ chưa đọc được nhật ký. Hãy kiểm tra SQLite rồi thử lại.',
    };
    throw new ActivityReadError(messages[response.status] ?? 'Không tải được nhật ký quản trị.', response.status);
  }
  return parseActivityPage(await response.json().catch(() => null), filter);
}
