import { adminFetch } from './adminFetch';
interface WriteResult {
  success: boolean;
  message?: string;
  error?: string;
  modifiedCount?: number;
}

export async function writeDashboard(
  token: string | null,
  refresh: () => Promise<void>,
  path: string,
  method: 'POST' | 'PATCH' | 'DELETE',
  body?: object,
): Promise<WriteResult> {
  if (!token) throw new Error('Phiên quản trị đã kết thúc.');
  const response = await adminFetch('/api/v1/system/' + path, {
    method,
    headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'application/json' },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const result: WriteResult | null = await response.json().catch(() => null);
  if (!response.ok || result?.success !== true) {
    // A failed batch can still have committed earlier chunks.
    if (result?.modifiedCount && result.modifiedCount > 0) await refresh();
    throw new Error(result?.error || `Thao tác quản trị thất bại (HTTP ${response.status}).`);
  }
  await refresh();
  return result;
}
