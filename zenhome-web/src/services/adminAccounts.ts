import { adminFetch } from './adminFetch';
import { ActivityReadError } from './adminActivity';

export const adminRoles = {
  monitor: { label: 'Giám sát', detail: 'Nhật ký, cảnh báo và tình trạng dịch vụ.' },
  support: { label: 'Hỗ trợ', detail: 'Có thể xem và xử lý phản hồi.' },
  operations: { label: 'Vận hành', detail: 'Có thể tạo và kiểm tra bản sao lưu.' },
} as const;
export type AccountRole = keyof typeof adminRoles;
export const permissions = {
  logs: 'Xem log máy chủ',
  'reports.read': 'Xem phản hồi',
  'reports.update': 'Đổi trạng thái phản hồi',
  'backups.read': 'Xem và kiểm tra sao lưu',
  'backups.create': 'Tạo bản sao lưu',
} as const;
export type Permission = keyof typeof permissions;
export const roleOptions: Record<AccountRole, Permission[]> = {
  monitor: ['logs'],
  support: ['logs', 'reports.read', 'reports.update'],
  operations: ['logs', 'reports.read', 'reports.update', 'backups.read', 'backups.create'],
};
export const rightsOf = (account: Identity) => account.permissions ?? roleOptions[account.role];
export function delegableRoles(manager?: Identity) {
  const roles = Object.keys(adminRoles) as AccountRole[];
  return !manager ? roles : manager.canManageAdmins ? roles.slice(0, roles.indexOf(manager.role) + 1) : [];
}
export function delegableRights(role: AccountRole, manager?: Identity): Permission[] {
  if (!manager) return roleOptions[role];
  if (!delegableRoles(manager).includes(role)) return [];
  return roleOptions[role].filter(p => manager.permissions?.includes(p));
}
export function toggleRight(role: AccountRole, selected: Permission[], key: Permission, enabled: boolean) {
  const set = new Set(selected);
  if (enabled) {
    set.add(key);
    if (key === 'reports.update') set.add('reports.read');
    if (key === 'backups.create') set.add('backups.read');
  } else {
    set.delete(key);
    if (key === 'reports.read') set.delete('reports.update');
    if (key === 'backups.read') set.delete('backups.create');
  }
  return roleOptions[role].filter(option => set.has(option));
}
export type Identity = { id: string; username: string; displayName: string; role: AccountRole; permissions?: Permission[]; canManageAdmins?: boolean };
export type AdminSession = { id: string; machine: string; createdAt: number; expiresAt: number };
export type AdminAccount = Identity & {
  enabled: boolean; version: number; createdAt: number; updatedAt: number; lastLoginAt: number | null;
  activationUntil: number | null; sessions: AdminSession[];
};
export type Directory = { asOf: number; accounts: AdminAccount[]; canAppoint?: boolean };
export type IssuedCode = { id: string; username: string; code: string; activationUntil: number };
export type Operation = 'edit' | 'lock' | 'unlock' | 'revokeAll' | 'revokeSession' | 'reset';
type Signed = { account: Identity; expiresAt: number; machine: string; sessionRef: string };
type Login = { changeRequired: true } | ({ changeRequired: false; token: string } & Signed);
export const statusNames = { open: 'Mới', investigating: 'Đang xử lý', resolved: 'Đã giải quyết' } as const;
export type ReportStatus = keyof typeof statusNames;
export type TeamReport = {
  id: string; status: ReportStatus; title: string; description: string; deviceModel: string; createdAt: number | null;
};
export type TeamBackup = { id: string; timestamp: string; docCount: number; sizeBytes: number };
export type TeamPreview = { totalDocuments: number; missingUid: number; sizeBytes: number };
const base = '/api/v1/admin-accounts';
export const isNamedSession = (token: string) => token.startsWith('zha1_');

type Options = { signal?: AbortSignal; method?: 'POST' | 'PATCH'; body?: unknown; timeout?: number };
async function request<T>(path: string, token: string, options: Options = {}): Promise<T> {
  const { method = 'GET', signal, body, timeout = 20_000 } = options;
  const local = new AbortController();
  const timer = !signal ? setTimeout(() => local.abort(), timeout + (token ? 120_000 : 0)) : undefined;
  try {
    const response = await adminFetch(path, {
      method, cache: 'no-store', redirect: 'error', signal: signal ?? local.signal,
      headers: { ...(token && { Authorization: 'Bearer ' + token }), ...(body !== undefined && { 'Content-Type': 'application/json' }) },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    const data = await response.json().catch(() => null);
    if (!response.ok || data?.success !== true) {
      const message = response.status === 429 && data?.code === 'TEMPORARILY_LIMITED' && typeof data.error === 'string' && data.error.length < 150
        ? data.error : response.status === 403 ? 'Tài khoản chưa được cấp quyền cho thao tác này.' :
        response.status === 429 && path === '/api/v1/backup/trigger' ? 'Bạn đã đạt giới hạn hai lần tạo trong 10 phút. Hãy thử lại sau.' :
        response.status === 429 ? 'Có quá nhiều yêu cầu. Hãy thử lại sau một phút.' :
        typeof data?.error === 'string' && data.error.length < 200 ? data.error : 'Không thể xử lý yêu cầu. Hãy kiểm tra phiên bản máy chủ.';
      throw new ActivityReadError(message, response.status);
    }
    return data as T;
  } catch (err) {
    if (err instanceof ActivityReadError) throw err;
    throw new ActivityReadError('Chưa nhận được phản hồi từ máy chủ. Hãy tải lại để kiểm tra kết quả.');
  } finally {
    clearTimeout(timer);
  }
}

const invalid = () => new ActivityReadError('Dữ liệu tài khoản trả về không hợp lệ.');
const isText = (s: unknown): s is string => typeof s === 'string' && s.length > 0 && s.length <= 128;
const isTime = (n: number) => Number.isSafeInteger(n) && n > 0 && n < 8.64e15;
const optionalTime = (n: number | null) => n === null || isTime(n);
function isIdentity(item: Identity) {
  return isText(item?.id) && isText(item?.username) && isText(item?.displayName)
    && Object.prototype.hasOwnProperty.call(adminRoles, item.role)
    && (item.canManageAdmins === undefined || typeof item.canManageAdmins === 'boolean')
    && (!item.canManageAdmins || Array.isArray(item.permissions))
    && (item.permissions === undefined || (Array.isArray(item.permissions) &&
      item.permissions.every(permission => roleOptions[item.role].includes(permission)) &&
      new Set(item.permissions).size === item.permissions.length &&
      (!item.permissions.includes('reports.update') || item.permissions.includes('reports.read')) &&
      (!item.permissions.includes('backups.create') || item.permissions.includes('backups.read'))));
}
export function checkDirectory(data: Directory): Directory {
  if (!isTime(data?.asOf) || (data.canAppoint !== undefined && typeof data.canAppoint !== 'boolean')
      || !Array.isArray(data.accounts) || data.accounts.some(a => !isIdentity(a)
      || typeof a.enabled !== 'boolean' || !Number.isSafeInteger(a.version) || a.version < 1
      || !isTime(a.createdAt) || !isTime(a.updatedAt) || !optionalTime(a.activationUntil) || !optionalTime(a.lastLoginAt)
      || !Array.isArray(a.sessions) || a.sessions.some(s => !isText(s?.id) || !isText(s.machine)
        || !isTime(s.createdAt) || !isTime(s.expiresAt) || s.expiresAt <= s.createdAt))) throw invalid();
  return data;
}
export async function readAccounts(token: string, signal: AbortSignal) {
  return checkDirectory(await request<Directory>(base, token, { signal }));
}
export async function readSelf(token: string, signal: AbortSignal) {
  const data = await request<Signed>(base + '/me', token, { signal });
  if (!isIdentity(data.account) || !isTime(data.expiresAt) || !isText(data.machine) || !/^[A-F0-9]{8}$/.test(data.sessionRef)) throw invalid();
  return data;
}
export async function loginAccount(username: string, password: string, newPassword?: string, machineName?: string) {
  const data = await request<Login>(base + '/login', '', { method: 'POST', body: { username, password, newPassword, machineName } });
  if (data.changeRequired === true) return data;
  if (data.changeRequired !== false || !isIdentity(data.account) || !isTime(data.expiresAt)
      || !/^zha1_[A-Za-z0-9_-]{43}$/.test(data.token)) throw invalid();
  return data;
}
export function changePassword(token: string, password: string, newPassword: string) {
  return request(base + '/password', token, { method: 'POST', body: { password, newPassword } });
}

function issued(result: IssuedCode): IssuedCode {
  if (!isText(result?.id) || !isText(result.username) || !isTime(result.activationUntil)
      || !/^[A-Za-z0-9_-]{24}$/.test(result.code)) throw invalid();
  return result;
}
export async function createAccount(token: string, body: Omit<Identity, 'id'>) {
  return issued(await request<IssuedCode>(base, token, { method: 'POST', body }));
}
export async function modifyAccount(token: string, account: AdminAccount, operation: Operation,
  fields: { displayName?: string; role?: AccountRole; sessionId?: string; permissions?: Permission[]; canManageAdmins?: boolean } = {}) {
  const result = await request<IssuedCode>(base + '/' + encodeURIComponent(account.id), token, {
    method: 'PATCH', body: { version: account.version, operation, ...fields, expectedUsername: account.username },
  });
  return operation === 'reset' || (operation === 'edit' && fields.canManageAdmins && !account.canManageAdmins)
    ? issued(result) : undefined;
}

export async function readReports(token: string, signal: AbortSignal) {
  const data = await request<{ reports: TeamReport[] }>(base + '/reports', token, { signal });
  if (!Array.isArray(data.reports) || data.reports.some(r => !isText(r?.id) || !isText(r.title)
    || !Object.prototype.hasOwnProperty.call(statusNames, r.status) || !optionalTime(r.createdAt))) throw invalid();
  return data.reports;
}
export async function setReportStatus(token: string, report: TeamReport, status: ReportStatus) {
  await request(base + '/reports/' + encodeURIComponent(report.id), token, {
    method: 'PATCH', body: { expected: report.status, status },
  });
}
export async function readBackups(token: string, signal: AbortSignal) {
  const data = await request<{ backups: TeamBackup[] }>('/api/v1/backup/list', token, { signal });
  if (!Array.isArray(data.backups)) throw new ActivityReadError('Không đọc được danh sách sao lưu.');
  return data.backups;
}
export async function createBackup(token: string) {
  await request('/api/v1/backup/trigger', token, { method: 'POST', timeout: 120_000 });
}
export async function previewBackup(token: string, id: string) {
  const data = await request<{ preview: TeamPreview }>('/api/v1/backup/preview/' + encodeURIComponent(id), token);
  return data.preview;
}
