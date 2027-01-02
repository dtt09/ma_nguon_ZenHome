import { useEffect, useState, type FormEvent } from 'react';
import {
  Check, ChevronRight, CircleCheck, Clock3, Copy, KeyRound, LockKeyhole, LockKeyholeOpen, Monitor,
  Pencil, RefreshCw, Search, ShieldCheck, UserPlus, Users, X,
} from 'lucide-react';
import { useJournalRead } from '../../hooks/useJournalRead';
import { ActivityReadError } from '../../services/adminActivity';
import { getAdminSecret } from '../../services/backupServerService';
import {
  adminRoles, permissions, roleOptions, rightsOf, toggleRight, type Permission, createAccount, modifyAccount, readAccounts, type AccountRole, type AdminAccount,
  delegableRoles, delegableRights, type AdminSession, type Identity, type IssuedCode, type Operation,
} from '../../services/adminAccounts';
import { danger, Dialog, Feedback, input, Loading, muted, panel, primary, secondary, when } from './AccountControls';

const roles = Object.keys(adminRoles) as AccountRole[];
const states = [
  { key: 'all', title: 'Tất cả', icon: Users, color: 'text-indigo-600 dark:text-indigo-400' },
  { key: 'active', title: 'Hoạt động', icon: CircleCheck, color: 'text-emerald-600 dark:text-emerald-400' },
  { key: 'pending', title: 'Chờ kích hoạt', icon: Clock3, color: 'text-amber-600 dark:text-amber-400' },
  { key: 'locked', title: 'Đã khóa', icon: LockKeyhole, color: 'text-rose-600 dark:text-rose-400' },
] as const;
const status = (a: AdminAccount) => !a.enabled ? 'locked' : a.activationUntil ? 'pending' : 'active';
const fold = (s: string) => s.toLowerCase().normalize('NFD').replace(/\p{M}/gu, '').replace(/đ/g, 'd').trim();
const actionCopy = {
  edit: ['Sửa thông tin', 'Lưu thay đổi', 'Các phiên hiện tại sẽ kết thúc. Admin cần đăng nhập lại để nhận quyền mới.'],
  lock: ['Khóa tài khoản', 'Khóa tài khoản', 'Mọi phiên sẽ kết thúc ngay. Tài khoản không thể đăng nhập cho đến khi bạn mở khóa.'],
  unlock: ['Mở khóa tài khoản', 'Mở khóa', 'Admin có thể đăng nhập lại. Các phiên cũ vẫn bị thu hồi.'],
  reset: ['Cấp lại mã kích hoạt', 'Cấp mã mới', 'Mật khẩu hoặc mã cũ sẽ hết hiệu lực và tất cả phiên sẽ kết thúc. Mã mới chỉ hiển thị một lần.'],
  revokeSession: ['Thu hồi một phiên', 'Thu hồi phiên', 'Chỉ máy được chọn sẽ bị đăng xuất. Các phiên khác vẫn hoạt động.'],
  revokeAll: ['Thu hồi mọi phiên', 'Thu hồi tất cả', 'Tất cả máy sẽ bị đăng xuất. Admin vẫn có thể đăng nhập lại bằng mật khẩu hiện tại.'],
} as const;
type Change = { kind: 'change'; account: AdminAccount; operation: Operation; session?: AdminSession };
type Modal = { kind: 'code'; value: IssuedCode } | { kind: 'sessions'; account: AdminAccount } | { kind: 'create' } | Change;
type OpenModal = (modal: Modal | null) => void;
const small = 'inline-flex min-h-9 items-center justify-center gap-1.5 rounded-lg px-2 py-1.5 text-xs font-semibold hover:bg-slate-100 dark:hover:bg-slate-800';

function ActivationCode({ value, close }: { value: IssuedCode; close: () => void }) {
  const [copied, setCopied] = useState('');
  async function copy() {
    try { await navigator.clipboard.writeText(value.code); setCopied('Đã sao chép mã.'); }
    catch { setCopied('Không thể sao chép tự động. Hãy chọn mã để sao chép thủ công.'); }
  }
  return <Dialog title="Mã kích hoạt một lần" close={close} busy={false}>
    <p>Gửi riêng mã này cho <strong className="break-all">{value.username}</strong>. Khi đăng nhập, chọn <strong>Tài khoản admin</strong> và dùng mã để đặt mật khẩu.</p>
    <div className="space-y-2 rounded-xl border border-indigo-200 bg-indigo-50 p-4 dark:border-indigo-900 dark:bg-indigo-950/50">
      <p className={'text-xs font-medium ' + muted}>Hết hạn lúc {when(value.activationUntil)} • Giờ Việt Nam</p>
      <code aria-label="Mã kích hoạt" className="block select-all break-all font-mono text-lg font-semibold tracking-wide text-indigo-900 dark:text-indigo-200">{value.code}</code>
      <button type="button" className={secondary} onClick={() => void copy()}><Copy className="size-4" /> Sao chép mã</button>
      {copied && <p role="status" className="text-xs">{copied}</p>}
    </div>
    <p className="text-amber-800 dark:text-amber-300">Sau khi đóng, bạn cần cấp mã mới nếu chưa lưu mã này.</p>
    <div className="flex justify-end"><button type="button" className={primary} onClick={close}><Check className="size-4" /> Đã lưu mã</button></div>
  </Dialog>;
}

function Sessions({ account, open }: { account: AdminAccount; open: OpenModal }) {
  const change = (operation: Operation, session?: AdminSession) => open({ kind: 'change', account, operation, session });
  return <Dialog title="Phiên đăng nhập" busy={false} close={() => open(null)}>
    <p className="break-words"><strong>{account.displayName}</strong> · {account.username}</p>
    <p className={'text-xs ' + muted}>Tên trong ngoặc kép do người đăng nhập tự đặt. Đối chiếu mã phiên trên máy của admin trước khi thu hồi. Thời gian theo giờ Việt Nam.</p>
    {account.sessions.length === 0 ? <p>Không có phiên đang hoạt động.</p> : <>
      <ul className="divide-y divide-slate-200 dark:divide-slate-800">
        {account.sessions.map(session => <li key={session.id} className="flex flex-wrap items-center justify-between gap-3 py-3">
          <div className="min-w-0 break-words"><p className="flex items-center gap-2 font-semibold [overflow-wrap:anywhere]"><Monitor className="size-4" aria-hidden />{session.machine}</p>
            <p className={'text-xs leading-5 ' + muted}>Phiên #{session.id.slice(0, 8).toUpperCase()}<br />Đăng nhập lúc {when(session.createdAt)}<br />Hết hạn lúc {when(session.expiresAt)}</p>
          </div>
          <button className={secondary} onClick={() => change('revokeSession', session)}>Thu hồi</button>
        </li>)}
      </ul>
      <div className="flex justify-end"><button className={danger} onClick={() => change('revokeAll')}>Thu hồi tất cả</button></div>
    </>}
  </Dialog>;
}

function Editor({ modal, open, onExpired, done, manager, canAppoint }: {
  manager?: Identity; canAppoint: boolean;
  modal: Change | { kind: 'create' }; open: OpenModal; onExpired: () => void; done: (message: string) => void;
}) {
  const account = modal.kind === 'change' ? modal.account : undefined;
  const [username, setUsername] = useState(account?.username || '');
  const [displayName, setDisplayName] = useState(account?.displayName || '');
  const [role, setRole] = useState<AccountRole>(account?.role || 'monitor');
  const [selected, select] = useState<Permission[]>(() => account ? rightsOf(account) : delegableRights('monitor', manager));
  const [senior, setSenior] = useState(account?.canManageAdmins === true);
  const level = canAppoint && !manager ? { canManageAdmins: senior } : {};
  const appointing = senior && !account?.canManageAdmins;
  const permitted = delegableRights(role, manager);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [title, submitTitle, note] = modal.kind === 'create'
    ? ['Tạo tài khoản admin', 'Tạo và cấp mã', 'Mã kích hoạt dùng một lần có hiệu lực trong 24 giờ.'] : actionCopy[modal.operation];
  const editing = modal.kind === 'create' || modal.operation === 'edit';
  const destructive = modal.kind === 'change' && modal.operation !== 'edit' && modal.operation !== 'unlock';
  const close = () => open(null);
  async function submit(event: FormEvent) {
    event.preventDefault();
    if (busy) return;
    const token = getAdminSecret();
    if (!token) { onExpired(); return; }
    setBusy(true);
    setError('');
    try {
      const issued = modal.kind === 'create'
        ? await createAccount(token, { displayName: displayName.trim(), username: username.trim(), role, permissions: selected, ...level })
        : await modifyAccount(token, modal.account, modal.operation, modal.operation === 'edit'
          ? { displayName: displayName.trim(), role, permissions: selected, ...level } : { sessionId: modal.session?.id });
      if (token !== getAdminSecret()) return;
      done(issued ? '' : 'Đã cập nhật tài khoản ' + username + '.');
      open(issued ? { kind: 'code', value: issued } : null);
    } catch (err) {
      if (err instanceof ActivityReadError && err.status === 401) { onExpired(); return; }
      setError(err instanceof ActivityReadError ? err.message : 'Chưa lưu được thay đổi.');
      if (err instanceof ActivityReadError && err.status === 409) done('');
    } finally { setBusy(false); }
  }

  return <Dialog title={title} close={close} busy={busy} wide={editing}>
    <form onSubmit={submit} className="space-y-4">
      {account && <div className="break-words rounded-xl bg-slate-100 p-3 dark:bg-slate-800">
        <p className="font-semibold">{account.displayName}</p>
        <p className={'text-xs ' + muted}>Tên đăng nhập cố định · {account.username} · {adminRoles[account.role].label}</p>
        {modal.kind === 'change' && modal.session && <p className="mt-1 font-medium">{modal.session.machine} · #{modal.session.id.slice(0, 8).toUpperCase()} · {when(modal.session.createdAt)}</p>}
      </div>}
      {modal.kind === 'create' && <label className="block space-y-1 font-semibold">
        <span>Tên đăng nhập <span className="font-normal text-indigo-700 dark:text-indigo-300">· cố định sau khi tạo</span></span>
        <input required autoComplete="off" autoCapitalize="none" spellCheck={false} minLength={3} maxLength={23}
          value={username} onChange={e => setUsername(e.target.value.toLowerCase())} className={input}
          placeholder="Ví dụ an.nguyen" />
        <span className={'block text-xs font-normal ' + muted}>3–23 ký tự, bắt đầu bằng chữ cái. Dùng chữ a–z, số, dấu chấm, gạch dưới hoặc gạch ngang.</span>
      </label>}
      {editing && <>
        <label className="block space-y-1 font-semibold">
          <span>Tên hiển thị</span>
          <input required maxLength={64} value={displayName} onChange={e => setDisplayName(e.target.value)} className={input}
            autoComplete="off" placeholder="Ví dụ Nguyễn An" />
        </label>
        <fieldset className="space-y-2">
          <legend className="mb-1 font-semibold">Quyền quản trị</legend>
          <div className="grid gap-2 sm:grid-cols-3">
          {delegableRoles(manager).map(key => <label key={key} className={'flex min-w-0 cursor-pointer items-start gap-2 rounded-xl border px-3 py-2.5 ' +
            (key === role ? 'border-indigo-500 bg-indigo-50 dark:bg-indigo-950/50' : 'border-slate-200 dark:border-slate-700')}>
            <input type="radio" name="role" className="mt-1 size-4 shrink-0 accent-indigo-600" value={key}
              checked={key === role} onChange={() => { setRole(key); select(delegableRights(key, manager)); }} />
            <span><span className="block font-semibold">{adminRoles[key].label}</span>
              <span className={'block text-xs leading-5 ' + muted}>{adminRoles[key].detail}</span></span>
          </label>)}
          </div>
        </fieldset>
        <fieldset className="space-y-2">
          <legend className="font-semibold">Quyền chi tiết</legend>
          <p className={'text-xs leading-5 ' + muted}>Mọi admin đều xem được hoạt động, cảnh báo và trạng thái dịch vụ. Chọn thêm trong phạm vi vai trò.</p>
          <div className="grid gap-1.5 sm:grid-cols-2">
            {!permitted.length && <p className={'text-xs ' + muted}>Không có quyền tùy chọn để cấp thêm.</p>}
            {permitted.map(key => <label key={key} className="flex cursor-pointer items-center gap-2 rounded-lg bg-slate-50 p-2 text-xs font-medium dark:bg-slate-800">
              <input type="checkbox" className="size-4 shrink-0 accent-indigo-600" checked={selected.includes(key)}
                onChange={e => select(toggleRight(role, selected, key, e.target.checked))} />
              <span>{permissions[key]}</span>
            </label>)}
          </div>
        </fieldset>
        {canAppoint && !manager && <div className="space-y-2 rounded-xl border border-indigo-200 bg-indigo-50 p-3 dark:border-indigo-800 dark:bg-indigo-950/40">
          <label className="flex cursor-pointer items-start gap-2 font-semibold">
            <input type="checkbox" className="mt-0.5 size-4 shrink-0 accent-indigo-600" checked={senior}
              disabled={busy || (account?.enabled === false && !account?.canManageAdmins)} onChange={e => setSenior(e.target.checked)} />
            <span>Admin cấp cao</span>
          </label>
          <p className={'text-xs leading-5 ' + muted}>Được đặt tên đăng nhập, cấp quyền, khóa và thu hồi phiên của admin thường trong phạm vi quyền được giao. Chỉ chủ hệ thống được bổ nhiệm hoặc hạ cấp.</p>
          {account?.enabled === false && !account.canManageAdmins && <p className="text-xs font-medium">Mở khóa tài khoản trước khi bổ nhiệm.</p>}
          {account && appointing && <p className="text-xs font-semibold leading-5">Mật khẩu, mã và phiên cũ sẽ hết hiệu lực. Hãy gửi mã kích hoạt mới trực tiếp cho người được bổ nhiệm.</p>}
          {account?.canManageAdmins && !senior && <p className="text-xs font-semibold leading-5">Quyền quản lý admin sẽ bị thu hồi và mọi phiên của tài khoản sẽ kết thúc.</p>}
        </div>}
      </>}
      <p className={muted}>{note}</p>
      <Feedback error={error} />
      <div className="sticky bottom-0 z-10 -mx-5 -mb-5 flex flex-wrap justify-end gap-2 border-t border-slate-200 bg-white px-5 py-3 shadow-[0_-8px_16px_-12px_rgb(15_23_42/0.2)] dark:border-slate-800 dark:bg-slate-900">
        <button type="button" disabled={busy} className={secondary} onClick={close}>Hủy</button>
        <button type="submit" disabled={busy || editing && !!account && displayName.trim() === account.displayName && role === account.role && senior === !!account.canManageAdmins && selected.join() === rightsOf(account).join()}
          className={destructive ? danger : primary}>{busy ? 'Đang xử lý…' : appointing && account && editing ? 'Bổ nhiệm và cấp mã' : submitTitle}</button>
      </div>
    </form>
  </Dialog>;
}
function AccountRow({ account, now, open }: { account: AdminAccount; now: number; open: OpenModal }) {
  const change = (operation: Operation) => open({ kind: 'change', account, operation });
  const expired = !!account.activationUntil && account.activationUntil <= now;
  const badge = !account.enabled ? 'bg-rose-50 text-rose-800 dark:bg-rose-950/60 dark:text-rose-200' :
    account.activationUntil ? 'bg-amber-50 text-amber-800 dark:bg-amber-950/60 dark:text-amber-200' :
    'bg-emerald-50 text-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-300';
  const label = !account.enabled ? 'Đã khóa' : expired ? 'Mã hết hạn' : account.activationUntil ? 'Chờ kích hoạt' : 'Hoạt động';
  return <li className="flex flex-wrap items-center justify-between gap-x-5 gap-y-3 px-4 py-4 sm:px-5">
    <div className="min-w-0 flex-1 basis-64">
      <div className="flex flex-wrap items-center gap-2">
        <h3 className="min-w-0 break-words text-sm font-bold">{account.displayName}</h3>
        {account.canManageAdmins && <span className="inline-flex items-center gap-1 rounded-full bg-indigo-50 px-2 py-0.5 text-xs font-semibold text-indigo-800 dark:bg-indigo-950 dark:text-indigo-200">
          <ShieldCheck className="size-3.5" aria-hidden />Admin cấp cao
        </span>}
        <span className={'rounded-full px-2 py-0.5 text-xs font-medium ' + badge}>{label}</span>
      </div>
      <p className={'mt-1 break-all text-xs ' + muted}>{account.username} · {adminRoles[account.role].label}</p>
      <details className="mt-1 text-xs leading-5">
        <summary className="cursor-pointer font-medium text-indigo-700 dark:text-indigo-300">Quyền chi tiết ({rightsOf(account).length}/{roleOptions[account.role].length})</summary>
        <p className={muted}>{['Hoạt động, cảnh báo và trạng thái', ...rightsOf(account).map(p => permissions[p])].join(' · ')}</p>
      </details>
    </div>
    <div className="min-w-0 flex-1 basis-48">
      <button className="flex items-center gap-1.5 text-left text-sm font-semibold text-indigo-700 hover:underline dark:text-indigo-300"
        onClick={() => open({ kind: 'sessions', account })}>
        <Monitor className="size-4 shrink-0" aria-hidden />{account.sessions.length} phiên đang mở<ChevronRight className="size-4" aria-hidden />
      </button>
      <p className={'mt-1 text-xs ' + muted}>{account.activationUntil
        ? (expired ? 'Mã hết hạn lúc ' : 'Mã dùng đến ') + when(account.activationUntil)
        : account.lastLoginAt ? 'Lần cuối ' + when(account.lastLoginAt) : 'Chưa đăng nhập'}</p>
    </div>
    <div className="-mx-2 flex flex-wrap items-center gap-1">
      <button className={small} onClick={() => change('edit')}><Pencil className="size-3.5" aria-hidden />Sửa quyền</button>
      {account.enabled && <button className={small} onClick={() => change('reset')}><KeyRound className="size-3.5" aria-hidden />Cấp lại mã</button>}
      {account.enabled
        ? <button className={small + ' text-rose-700 dark:text-rose-300'} onClick={() => change('lock')}><LockKeyhole className="size-3.5" aria-hidden />Khóa</button>
        : <button className={small + ' text-indigo-700 dark:text-indigo-300'} onClick={() => change('unlock')}><LockKeyholeOpen className="size-3.5" aria-hidden />Mở khóa</button>}
    </div>
  </li>;
}

export default function AdminAccountsView({ onExpired, manager }: { onExpired: () => void; manager?: Identity }) {
  const [refresh, setRefresh] = useState(0);
  const [modal, open] = useState<Modal | null>(null);
  const [query, setQuery] = useState('');
  const [role, setRole] = useState<AccountRole | 'senior' | ''>('');
  const [filter, setFilter] = useState<typeof states[number]['key']>('all');
  const [notice, setNotice] = useState('');
  const reload = () => setRefresh(n => n + 1);
  const { data, loading, error } = useJournalRead('admin-directory', readAccounts, onExpired, refresh, true);
  const accounts = data?.accounts ?? [];
  const now = data?.asOf ?? Date.now();
  const selected = modal?.kind === 'sessions' ? accounts.find(a => a.id === modal.account.id) : undefined;
  const visible = accounts.filter(a => (filter === 'all' || status(a) === filter) && (!role || (role === 'senior' ? a.canManageAdmins : a.role === role))
    && fold(a.displayName + ' ' + a.username).includes(fold(query)));
  const sessionCount = accounts.reduce((sum, a) => sum + a.sessions.length, 0);
  const clear = () => { setQuery(''); setRole(''); setFilter('all'); };
  const done = (message: string) => { setNotice(message); reload(); };
  useEffect(() => {
    if (!notice) return;
    const timer = setTimeout(() => setNotice(''), 5000);
    return () => clearTimeout(timer);
  }, [notice]);

  return <section className="mx-auto max-w-7xl space-y-5" aria-label="Quản lý tài khoản admin">
    <div className="flex flex-wrap items-center justify-between gap-4">
      <div className="min-w-0">
        <h1 className="text-2xl font-bold tracking-tight">Tài khoản admin</h1>
        <p className={'mt-1 text-sm leading-6 ' + muted}>{manager
          ? 'Bạn được quản lý admin thường trong phạm vi quyền của mình. Tên đăng nhập cố định sau khi tạo.'
          : 'Chủ hệ thống và admin cấp cao được đặt tên đăng nhập cố định. Chỉ chủ hệ thống được chỉ định admin cấp cao.'}</p>
      </div>
      <div className="flex flex-wrap gap-2">
        <button className={secondary} aria-label="Tải lại tài khoản" title="Tải lại" disabled={loading} onClick={reload}>
          <RefreshCw aria-hidden className={'size-4 ' + (loading ? 'animate-spin' : '')} />
        </button>
        {data && <button className={primary} onClick={() => open({ kind: 'create' })}><UserPlus aria-hidden className="size-4" />Tạo admin</button>}
      </div>
    </div>
    <Feedback error={error} retry={reload} />
    {!data && !error && <Loading />}
    {!data && error && <p className={'text-sm ' + muted}>Cần đăng nhập với quyền chủ hệ thống hoặc admin cấp cao được chỉ định.</p>}
    {notice && <p role="status" className="rounded-xl bg-emerald-50 p-3 text-sm text-emerald-800 dark:bg-emerald-950 dark:text-emerald-200">{notice}</p>}
    {data && <>
      <div className="grid grid-cols-1 gap-2 min-[370px]:grid-cols-2 sm:gap-3 lg:grid-cols-4" aria-label="Lọc theo trạng thái">
        {states.map(({ key, title, icon: Icon, color }) => <button key={key} aria-pressed={filter === key} onClick={() => setFilter(key)}
          className={panel + ' flex min-w-0 flex-col items-start justify-between gap-2 p-3 text-left transition sm:p-4 ' +
            (filter === key ? 'ring-2 ring-indigo-500' : 'hover:border-indigo-400')}>
          <div className="flex w-full items-center justify-between gap-1">
            <span className={'text-xs font-semibold sm:text-sm ' + muted}>{title}</span>
            <Icon aria-hidden className={'hidden size-4 shrink-0 sm:block ' + color} />
          </div>
          <span className="text-2xl font-bold tabular-nums">{key === 'all' ? accounts.length : accounts.filter(a => status(a) === key).length}</span>
        </button>)}
      </div>
      <div className={panel}>
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-200 p-4 dark:border-slate-800 sm:p-5">
          <div>
            <h2 className="font-bold">Danh sách admin</h2>
            <p className={'mt-1 text-xs ' + muted}>{visible.length}/{accounts.length} tài khoản · Tổng {sessionCount} phiên</p>
          </div>
          <div className="flex min-w-0 flex-1 basis-60 flex-wrap gap-2 sm:max-w-lg">
            <div className="relative min-w-0 flex-1 basis-48">
              <Search className={'pointer-events-none absolute left-3 top-3 size-4 ' + muted} aria-hidden />
              <input className={input + ' pl-9 pr-8'} aria-label="Tìm theo tên admin" placeholder="Tên hoặc tài khoản"
                type="text" value={query} maxLength={80} onChange={e => setQuery(e.target.value)} />
              {query && <button className="absolute right-2 top-2 p-1" aria-label="Bỏ tìm kiếm" onClick={() => setQuery('')}><X className="size-4" /></button>}
            </div>
            <select className={input + ' sm:w-auto'} value={role} aria-label="Lọc quyền quản trị" onChange={e => setRole(e.target.value as AccountRole | 'senior' | '')}>
              <option value="">Tất cả quyền</option>
              {data.canAppoint && !manager && <option value="senior">Admin cấp cao</option>}
              {delegableRoles(manager).map(key => <option key={key} value={key}>{adminRoles[key].label}</option>)}
            </select>
          </div>
        </div>
        {visible.length ? <ul className="divide-y divide-slate-100 dark:divide-slate-800">
          {visible.map(account => <AccountRow key={account.id} account={account} now={now} open={open} />)}
        </ul> : <div className="mx-auto max-w-lg px-4 py-9 text-center">
          <div className="mx-auto mb-3 grid size-12 place-items-center rounded-2xl bg-indigo-50 text-indigo-700 dark:bg-indigo-950 dark:text-indigo-300">
            {accounts.length ? <Search className="size-6" /> : <ShieldCheck className="size-6" />}
          </div>
          <p className="font-semibold">{accounts.length ? 'Không tìm thấy admin phù hợp' : manager ? 'Chưa có admin trong phạm vi quản lý' : 'Chưa có tài khoản admin riêng'}</p>
          <p className={'mt-1.5 text-sm leading-6 ' + muted}>{accounts.length ? 'Hãy đổi từ khóa hoặc bỏ bớt bộ lọc.' :
            manager ? 'Chưa có admin thường trong phạm vi bạn quản lý. Chọn Tạo admin để cấp tài khoản.' :
            'Chọn Tạo admin để cấp mã kích hoạt cho người đầu tiên. Tài khoản khách hàng Firebase không tự nhận quyền quản trị.'}</p>
          {!!accounts.length && <button className={secondary + ' mt-3'} onClick={clear}>Bỏ bộ lọc</button>}
        </div>}
        <div className={'flex flex-wrap justify-between gap-2 border-t border-slate-200 px-4 py-3 text-xs leading-5 dark:border-slate-800 ' + muted}>
          <span>Cập nhật lúc {when(now)} · Giờ Việt Nam</span><span>Tự làm mới mỗi 15 giây</span>
        </div>
      </div>
      <div className="grid gap-4 md:grid-cols-3">
        {roles.map(key => <div key={key} className="min-w-0 border-l-2 border-indigo-300 pl-3 dark:border-indigo-800">
          <h3 className="text-sm font-semibold">{adminRoles[key].label}</h3>
          <p className={'mt-1 text-xs leading-5 ' + muted}>{adminRoles[key].detail}</p>
        </div>)}
      </div>
    </>}
    {modal?.kind === 'code' && <ActivationCode value={modal.value} close={() => { open(null); clear(); }} />}
    {selected && <Sessions account={selected} open={open} />}
    {(modal?.kind === 'create' || modal?.kind === 'change') && <Editor modal={modal} open={open} onExpired={onExpired} done={done} manager={manager} canAppoint={data?.canAppoint === true} />}
  </section>;
}
