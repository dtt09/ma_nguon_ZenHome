import { adminFetch } from './adminFetch';
export interface BackupPreview {
  revision: string;
  createdAt: string;
  sizeBytes: number;
  totalDocuments: number;
  missingUid: number;
  counts: { profiles: number; related: number; schedules: number; timers: number };
}

export class RestoreError extends Error {
  constructor(message: string, readonly status?: number) { super(message); }
}

const unknownResult = 'Chưa xác nhận được kết quả khôi phục. Hãy kiểm tra dữ liệu và nhật ký trước khi thử lại.';
function failed(status: number, writing: boolean) {
  const messages: Record<number, string> = {
    401: 'Phiên quản trị đã hết hạn. Vui lòng đăng nhập lại.',
    403: 'Tài khoản chưa được phép khôi phục dữ liệu.',
    404: 'Không tìm thấy bản sao lưu trên máy chủ này hoặc máy chủ chưa hỗ trợ kiểm tra tệp.',
    409: 'Tệp đã thay đổi. Hãy kiểm tra lại nội dung trước khi xác nhận.',
    422: 'Bản sao lưu thiếu dữ liệu, sai định dạng hoặc không khớp số tài liệu. Hãy chọn bản khác.',
    423: 'Máy chủ đang khôi phục dữ liệu. Hãy đợi tác vụ hiện tại kết thúc.',
    428: 'Chưa xác nhận. Máy chủ chưa thực hiện khôi phục.',
    429: 'Quá nhiều yêu cầu. Vui lòng thử lại sau.',
  };
  return new RestoreError(messages[status] ?? (writing ? unknownResult : 'Chưa thể kiểm tra tệp sao lưu.'), status);
}

function count(value: unknown): value is number {
  return typeof value === 'number' && Number.isSafeInteger(value) && value >= 0;
}

export async function previewBackup(id: string, token: string, signal: AbortSignal): Promise<BackupPreview> {
  const response = await adminFetch('/api/v1/backup/preview/' + encodeURIComponent(id), {
    headers: { Authorization: 'Bearer ' + token }, signal, cache: 'no-store', redirect: 'error',
  });
  if (!response.ok) throw failed(response.status, false);
  const result = await response.json().catch(() => null);
  const data = result?.preview;
  const counts = data?.counts;
  if (result?.success !== true || typeof data?.revision !== 'string' || !/^[0-9a-f]{64}$/.test(data.revision)
      || typeof data.createdAt !== 'string' || !Number.isFinite(Date.parse(data.createdAt))
      || !count(data.sizeBytes) || !data.sizeBytes || !count(data.totalDocuments) || !count(data.missingUid)
      || !count(counts?.profiles) || !count(counts.related) || !count(counts.schedules) || !count(counts.timers)
      || data.missingUid > counts.profiles
      || counts.profiles + counts.related + counts.schedules + counts.timers !== data.totalDocuments) {
    throw new RestoreError('Không xác nhận được nội dung bản sao lưu. Hãy kiểm tra phiên bản máy chủ.');
  }
  return data;
}

export async function restoreBackup(id: string, token: string, preview: BackupPreview) {
  if (!preview.totalDocuments || !/^[0-9a-f]{64}$/.test(preview.revision)) {
    throw new RestoreError('Cần kiểm tra bản sao lưu có dữ liệu trước khi khôi phục.');
  }
  const response = await adminFetch('/api/v1/backup/restore/' + encodeURIComponent(id), {
    method: 'POST', headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
    body: JSON.stringify({ revision: preview.revision }), redirect: 'error', cache: 'no-store',
    signal: AbortSignal.timeout(240_000),
  }).catch(() => { throw new RestoreError(unknownResult); });
  if (!response.ok) throw failed(response.status, true);
  const data = await response.json().catch(() => null);
  if (data?.success !== true || !count(data.restoredDocuments) || !count(data.skippedDocuments)
      || data.restoredDocuments + data.skippedDocuments !== preview.totalDocuments) {
    throw new RestoreError(unknownResult);
  }
  return { restored: data.restoredDocuments as number, skipped: data.skippedDocuments as number };
}
