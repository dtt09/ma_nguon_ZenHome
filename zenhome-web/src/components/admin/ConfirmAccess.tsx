import { useEffect, useRef, useState, type FormEvent } from 'react';
import { createRoot } from 'react-dom/client';
import { Fingerprint, LockKeyhole, ShieldCheck } from 'lucide-react';
import type { ApprovalChallenge, Confirmation } from '../../services/adminFetch';
import { Feedback, input, muted, primary, secondary } from './AccountControls';

type Props = { challenge: ApprovalChallenge; token: string; origin: string; finish: (result: Confirmation) => void };
function ConfirmAccess({ challenge, token, origin, finish }: Props) {
  const ref = useRef<HTMLDialogElement>(null);
  const secret = useRef<HTMLInputElement>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [terminal, setTerminal] = useState(false);
  const passkey = challenge.mode === 'passkey';
  const reading = challenge.scope === 'read';
  const label = challenge.mode === 'account' ? 'Mật khẩu admin' : 'Master Secret';
  const cancel = () => finish({ ok: false, error: 'Đã hủy xác thực. Thao tác chưa được thực hiện.' });
  useEffect(() => {
    const dialog = ref.current!;
    dialog.showModal();
    secret.current?.focus();
    const start = Date.now();
    const check = window.setInterval(() => {
      if (sessionStorage.getItem('zenhome_admin_key') !== token || Date.now() - start >= 120_000) {
        finish({ ok: false, error: 'Yêu cầu xác thực đã hết hạn.' });
      }
    }, 1000);
    return () => { clearInterval(check); dialog.close(); };
  }, [token, finish]);

  async function submit(event: FormEvent) {
    event.preventDefault();
    if (busy || terminal) return;
    setBusy(true); setError('');
    try {
      const proof = passkey
        ? { response: await (await import('@simplewebauthn/browser')).startAuthentication({ optionsJSON: challenge.options! }) }
        : { password: secret.current?.value };
      if (secret.current) secret.current.value = '';
      if (sessionStorage.getItem('zenhome_admin_key') !== token || !ref.current?.open) return;
      const response = await fetch(origin + '/api/v1/auth/confirm', {
        method: 'POST', cache: 'no-store', redirect: 'error',
        headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'application/json' },
        body: JSON.stringify({ challenge: challenge.challenge, ...proof }), signal: AbortSignal.timeout(15_000),
      });
      const data = await response.json().catch(() => null);
      if (response.status === 401) {
        finish({ ok: false, expired: true, error: 'Phiên đã hết hạn hoặc bị thu hồi.' }); return;
      }
      if (!response.ok || data?.success !== true || data.scope !== challenge.scope) {
        setTerminal([409, 429].includes(response.status));
        setError(data?.error || 'Không thể xác thực. Vui lòng thử lại.');
        return;
      }
      finish({ ok: true, approval: data.approval });
    } catch {
      setError(passkey ? 'Chưa xác minh được Passkey. Hãy thử lại.' : 'Không nhận được xác nhận từ máy chủ. Thao tác chưa được gửi.');
    } finally { setBusy(false); }
  }

  return <dialog ref={ref} aria-labelledby="admin-approval-title" data-admin-confirm="" onCancel={e => { e.preventDefault(); if (!busy) cancel(); }}
    className="fixed inset-0 m-auto max-h-[92dvh] w-[calc(100%-2rem)] max-w-md overflow-y-auto rounded-2xl bg-white text-slate-900 shadow-2xl backdrop:bg-slate-950/80 backdrop:backdrop-blur-md dark:bg-slate-900 dark:text-slate-100">
    <form onSubmit={submit} className="space-y-4 p-5 text-sm sm:p-6">
      <div className="flex items-center gap-3">
        <div className="grid size-10 shrink-0 place-items-center rounded-xl bg-indigo-50 text-indigo-700 dark:bg-indigo-950 dark:text-indigo-300"><ShieldCheck aria-hidden className="size-5" /></div>
        <h2 className="text-lg font-bold" id="admin-approval-title">Xác thực lại</h2>
      </div>
      <div className="space-y-1 rounded-xl bg-slate-100 p-3.5 dark:bg-slate-800">
        <p className="font-semibold">{challenge.title}</p>
        {challenge.detail && <p className="break-words font-medium text-indigo-700 dark:text-indigo-300">{challenge.detail}</p>}
        <p className={'text-xs leading-5 ' + muted}>{reading
          ? 'Sau khi xác thực, bạn có thể đọc dữ liệu quản trị trong 5 phút. Hủy sẽ khóa phiên hiện tại.'
          : 'Xác nhận chỉ áp dụng một lần cho yêu cầu vừa chọn. Bạn có thể hủy trước khi thực hiện.'}</p>
      </div>
      {!passkey && !terminal && <label className="block space-y-1.5 font-semibold"><span>{label}</span>
        <input ref={secret} type="password" required maxLength={challenge.mode === 'account' ? 128 : 1024}
          className={input} autoComplete="current-password" disabled={busy} />
      </label>}
      <Feedback error={error} />
      <div className="flex flex-wrap justify-end gap-2">
        <button type="button" onClick={cancel} className={secondary} disabled={busy}>{reading ? 'Khóa phiên' : 'Hủy'}</button>
        {!terminal && <button type="submit" className={primary} disabled={busy}>
          {passkey ? <Fingerprint className="size-4" aria-hidden /> : <LockKeyhole className="size-4" aria-hidden />}
          {busy ? 'Đang xác thực…' : passkey ? 'Xác nhận bằng Passkey' : 'Xác thực'}
        </button>}
      </div>
    </form>
  </dialog>;
}

export function confirmAccess(challenge: ApprovalChallenge, token: string, origin: string): Promise<Confirmation> {
  return new Promise(resolve => {
    const host = document.createElement('div');
    document.body.appendChild(host);
    const root = createRoot(host);
    let finished = false;
    function finish(result: Confirmation) {
      if (finished) return;
      finished = true;
      root.unmount(); host.remove(); resolve(result);
    }
    root.render(<ConfirmAccess challenge={challenge} token={token} origin={origin} finish={finish} />);
  });
}
