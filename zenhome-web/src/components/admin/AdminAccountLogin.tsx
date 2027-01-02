import React, { useState } from 'react';
import { ArrowRight, KeyRound, LoaderCircle } from 'lucide-react';
import { loginAccount } from '../../services/adminAccounts';
import { ActivityReadError } from '../../services/adminActivity';

const input = 'mt-1.5 w-full min-w-0 rounded-xl border border-slate-700 bg-slate-950/70 px-3.5 py-3 text-sm font-normal text-white outline-none placeholder:text-slate-500 focus:border-teal-400 focus:ring-2 focus:ring-teal-400/20';

export function AdminAccountLogin({ onLoginSuccess, busy, onPending }: {
  onLoginSuccess: (token: string) => void; busy: boolean; onPending: (pending: boolean) => void;
}) {
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [machineName, setMachineName] = useState('');
  const [activate, setActivate] = useState(false);
  const [next, setNext] = useState('');
  const [confirm, setConfirm] = useState('');
  const [error, setError] = useState('');
  const reset = () => { setActivate(false); setNext(''); setConfirm(''); setPassword(''); setError(''); };

  async function submit(event: React.FormEvent) {
    event.preventDefault();
    if (busy) return;
    if (activate && next !== confirm) { setError('Hai mật khẩu mới chưa khớp.'); return; }
    onPending(true);
    setError('');
    try {
      const result = await loginAccount(username.trim(), password, activate ? next : undefined, machineName.trim() || undefined);
      if (result.changeRequired) { setActivate(true); return; }
      try {
        sessionStorage.removeItem('zenhome_passkey_name');
        sessionStorage.setItem('zenhome_auth_method', 'account');
        sessionStorage.setItem('zenhome_admin_key', result.token);
      } catch {
        void fetch('/api/v1/auth/logout', { method: 'POST', redirect: 'error',
          headers: { Authorization: 'Bearer ' + result.token } }).catch(() => {});
        setError('Trình duyệt chưa cho phép lưu phiên. Hãy bật quyền lưu trữ và đăng nhập lại.');
        return;
      }
      onLoginSuccess(result.token);
    } catch (err) {
      if (activate && err instanceof ActivityReadError && err.status === 401) reset();
      setError(err instanceof ActivityReadError ? err.message : 'Chưa thể đăng nhập.');
    } finally { onPending(false); }
  }

  return <form onSubmit={submit} className="space-y-4 text-sm text-slate-200">
    {activate ? <>
      <div className="flex items-start gap-3 rounded-xl border border-teal-400/20 bg-teal-500/10 p-3 text-teal-100">
        <KeyRound className="mt-1 size-4 shrink-0" aria-hidden />
        <p>Đặt mật khẩu cho <strong className="break-all">{username}</strong>. Dùng từ 12 đến 128 ký tự, không có khoảng trắng ở hai đầu.</p>
      </div>
      <input type="hidden" autoComplete="username" value={username} />
      <label className="block font-medium">Mật khẩu mới
        <input type="password" autoFocus required minLength={12} maxLength={128} autoComplete="new-password" className={input}
          value={next} onChange={e => setNext(e.target.value)} />
      </label>
      <label className="block font-medium">Nhập lại mật khẩu mới
        <input type="password" required minLength={12} maxLength={128} autoComplete="new-password" className={input}
          value={confirm} onChange={e => setConfirm(e.target.value)} />
      </label>
    </> : <>
      <label className="block font-medium">Tên đăng nhập
        <input required autoFocus autoComplete="username" autoCapitalize="none" spellCheck={false} maxLength={23}
          className={input} value={username} onChange={e => setUsername(e.target.value)} placeholder="Ví dụ an.nguyen" />
      </label>
      <label className="block font-medium">Mật khẩu hoặc mã kích hoạt
        <input required type="password" autoComplete="current-password" maxLength={128} className={input}
          value={password} onChange={e => setPassword(e.target.value)} />
      </label>
      <label className="block font-medium">Tên máy <span className="font-normal text-slate-400">(tùy chọn)</span>
        <input autoComplete="off" maxLength={28} className={input} placeholder="Ví dụ Máy quầy lễ tân"
          value={machineName} onChange={e => setMachineName(e.target.value)} />
      </label>
      <p className="text-xs leading-5 text-slate-400">Lần đầu đăng nhập, dùng mã do chủ hệ thống cấp để đặt mật khẩu riêng.</p>
    </>}
    {error && <p role="alert" className="rounded-xl bg-rose-400/10 p-3 text-sm text-rose-200">{error}</p>}
    <button type="submit" disabled={busy} className="flex w-full items-center justify-center gap-2 rounded-xl bg-teal-400 px-4 py-3 font-bold text-slate-950 hover:bg-teal-300 disabled:opacity-60">
      {busy ? 'Đang xác thực' : activate ? 'Kích hoạt và đăng nhập' : 'Đăng nhập'}
      {busy ? <LoaderCircle className="size-4 animate-spin" /> : <ArrowRight className="size-4" />}
    </button>
    {activate && <button type="button" disabled={busy} onClick={reset} className="block w-full text-center text-sm text-teal-300">Dùng tài khoản khác</button>}
  </form>;
}
