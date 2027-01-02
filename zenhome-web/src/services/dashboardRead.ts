import { adminFetch } from './adminFetch';
export type DataSource = 'emulator' | 'cloud' | 'unknown';

export class DashboardReadError extends Error {
  constructor(message: string, readonly status?: number) {
    super(message);
  }
}

export async function readDashboard(token: string, force: boolean, signal: AbortSignal) {
  const response = await adminFetch('/api/v1/system/dashboard-sync' + (force ? '?force=true' : ''), {
    headers: { Authorization: 'Bearer ' + token },
    signal, redirect: 'error', cache: 'no-store',
  });
  if (!response.ok) {
    const messages: Record<number, string> = {
      401: 'Phiên quản trị đã hết hạn. Vui lòng đăng nhập lại.',
      403: 'Tài khoản chưa được phép đọc dữ liệu quản trị.',
      404: 'Không tìm thấy API đồng bộ. Hãy kiểm tra phiên bản máy chủ.',
      429: 'Có quá nhiều yêu cầu. Vui lòng thử lại sau.',
      503: 'Máy chủ chưa đọc được dữ liệu Firestore.',
    };
    throw new DashboardReadError(messages[response.status] || `Không đồng bộ được dữ liệu (HTTP ${response.status}).`, response.status);
  }
  const data = await response.json().catch(() => null);
  if (data?.success !== true || !Array.isArray(data.customers) || !Array.isArray(data.databaseDocs) ||
      !Array.isArray(data.crashLogs) || !Array.isArray(data.bugReports) || !data.stats ||
      !Number.isFinite(data.stats.totalDevices) || data.stats.totalDevices < 0 ||
      data.customers.some((home: any) => !home || typeof home.id !== 'string' || !Array.isArray(home.devices)) ||
      data.databaseDocs.some((doc: any) => !doc || typeof doc.path !== 'string' ||
        typeof doc.id !== 'string' || typeof doc.collection !== 'string')) {
    throw new DashboardReadError('API trả về dữ liệu thiếu hoặc sai định dạng. Hãy kiểm tra máy chủ.');
  }
  return data;
}

// Older Dev servers report the emulator through their authenticated status endpoint.
export async function detectDataSource(token: string, signal: AbortSignal): Promise<DataSource> {
  try {
    const response = await adminFetch('/api/backup-server/status', {
      headers: { Authorization: 'Bearer ' + token }, signal, redirect: 'error', cache: 'no-store',
    });
    if (!response.ok) return 'unknown';
    const status = await response.json();
    const firestore = status?.subsystems?.firestore;
    if (firestore?.region === 'local' || status?.region === 'local') return 'emulator';
  } catch { /* Source metadata is optional. A completed dashboard read stays usable. */ }
  return 'unknown';
}

const sectionNames: Record<string, string> = {
  sessions: 'phiên đăng nhập', crash_logs: 'nhật ký lỗi', bug_reports: 'báo cáo',
  app_version: 'phiên bản ứng dụng', devices: 'thiết bị',
};

export function describeIssues(issues: unknown): string {
  if (!Array.isArray(issues) || !issues.length) return '';
  const labels = issues.map(issue => typeof issue === 'string' && Object.prototype.hasOwnProperty.call(sectionNames, issue)
    ? sectionNames[issue] : 'mục khác');
  return 'Chưa tải đủ dữ liệu về ' + [...new Set(labels)].join(', ') + '.';
}
