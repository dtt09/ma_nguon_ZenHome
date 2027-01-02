export interface ApprovalChallenge {
  challenge: string;
  mode: 'account' | 'master' | 'passkey';
  scope: 'read' | 'once';
  title: string;
  detail?: string;
  expiresAt: number;
  options?: import('@simplewebauthn/browser').PublicKeyCredentialRequestOptionsJSON;
}

type Confirmation = { ok: true; approval?: string } | { ok: false; expired?: boolean; error: string };
const reads = new Map<string, Promise<Confirmation>>();
export function waitingForConfirmation() { return typeof document !== 'undefined' && !!document.querySelector('dialog[data-admin-confirm]'); }
const declined = (message: string) => Response.json({ success: false, error: message }, { status: 428 });
export function isChallenge(v: any): v is ApprovalChallenge {
  return v?.code === 'REAUTH_REQUIRED' && /^[A-Za-z0-9_-]{43}$/.test(v?.challenge)
    && ['account', 'master', 'passkey'].includes(v.mode) && ['once', 'read'].includes(v.scope)
    && typeof v.title === 'string' && v.title.length > 0 && v.title.length <= 100 && Number.isSafeInteger(v.expiresAt)
    && (v.detail === undefined || (typeof v.detail === 'string' && v.detail.length <= 100))
    && (v.mode !== 'passkey' || v.options?.challenge === v.challenge);
}

// Only the configured local development proxy can differ from the WebAdmin origin.
export function approvedOrigin(url: URL, current: URL) {
  return ['https:', 'http:'].includes(url.protocol) && !url.username && !url.password && (url.origin === current.origin ||
    (['3000', '5173'].includes(current.port) && url.hostname === current.hostname &&
      url.protocol === current.protocol && url.port === '5000'));
}

export async function adminFetch(path: string, init: RequestInit = {}): Promise<Response> {
  // Block credential forwarding before the first request, including a URL typed in the API console.
  if (typeof window !== 'undefined' && window.location?.href &&
      !approvedOrigin(new URL(path, window.location.href), new URL(window.location.href))) {
    return Response.json({ success: false, error: 'Chỉ được gửi yêu cầu đến máy chủ WebAdmin hiện tại.' }, { status: 403 });
  }
  const response = await fetch(path, { ...init, redirect: 'error', cache: 'no-store' });
  if (response.status !== 428 || typeof window === 'undefined') return response;
  const challenge = await response.clone().json().catch(() => null);
  if (!isChallenge(challenge)) return response;
  const url = new URL(path, location.href);
  if (!approvedOrigin(url, new URL(location.href))) return response;
  const headers = new Headers(init.headers);
  const token = /^Bearer (\S+)$/i.exec(headers.get('Authorization') || '')?.[1];
  if (!token || sessionStorage.getItem('zenhome_admin_key') !== token || init.signal?.aborted) return response;
  const scope = challenge.scope;
  let pending = scope === 'read' && reads.get(token);
  if (!pending) {
    pending = import('../components/admin/ConfirmAccess').then(({ confirmAccess }) => confirmAccess(challenge, token, url.origin));
    if (scope === 'read') reads.set(token, pending);
  }
  let result: Confirmation;
  try { result = await pending; }
  finally { if (reads.get(token) === pending) reads.delete(token); }
  if (sessionStorage.getItem('zenhome_admin_key') !== token) return declined('Phiên đăng nhập đã thay đổi.');
  if (!result.ok) {
    if (result.expired || scope === 'read') window.dispatchEvent(new Event('zenhome:lock'));
    return declined(result.error);
  }
  if (scope === 'once') {
    if (!result.approval || !/^[A-Za-z0-9_-]{43}$/.test(result.approval)) return declined('Mã xác nhận không hợp lệ.');
    headers.set('X-ZenHome-Approval', result.approval);
  }
  // Only retry an explicit 428 once. Never resubmit a write after timeouts or network errors.
  if (init.signal?.aborted) return declined('Yêu cầu đã hết thời gian chờ. Vui lòng thực hiện lại.');
  return fetch(path, { ...init, headers, redirect: 'error', cache: 'no-store' });
}
export type { Confirmation };
