import { useEffect, useState, type FormEvent } from 'react';
import { Archive, Check, History, KeyRound, LogOut, MessageSquare, RefreshCw, ShieldCheck } from 'lucide-react';
import { useJournalRead } from '../../hooks/useJournalRead';
import { ActivityReadError } from '../../services/adminActivity';
import {
  adminRoles, rightsOf, changePassword, createBackup, previewBackup, readBackups, readReports, readSelf, setReportStatus, statusNames,
  type ReportStatus, type TeamPreview, type TeamReport,
} from '../../services/adminAccounts';
import { getAdminSecret } from '../../services/backupServerService';
import { Dialog, Feedback, input, Loading, muted, panel, primary, secondary, when } from './AccountControls';
import AdminActivityView from './AdminActivityView';
import AdminAccountsView from './AdminAccountsView';

type Access = { onExpired: () => void };
type ConsoleProps = Access & { onLogout: () => void; onPasswordChanged: () => void };
type Tab = 'journal' | 'reports' | 'backup' | 'admins';

function useOperation(onExpired: () => void) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [refresh, setRefresh] = useState(0);
  const reload = () => setRefresh(n => n + 1);
  async function run(work: (token: string) => Promise<void>) {
    if (busy) return;
    const token = getAdminSecret();
    if (!token) { onExpired(); return; }
    setBusy(true);
    setError('');
    try {
      await work(token);
      reload();
    } catch (err) {
      if (err instanceof ActivityReadError && err.status === 401) { onExpired(); return; }
      setError(err instanceof ActivityReadError ? err.message : 'Chưa thể thực hiện yêu cầu.');
      if (err instanceof ActivityReadError && err.status === 409) reload();
    } finally { setBusy(false); }
  }
  return { busy, error, run, reload, refresh, clear: () => setError('') };
}

function PasswordDialog({ close, onExpired, onPasswordChanged }: Access & {
  close: () => void; onPasswordChanged: () => void;
}) {
  const [current, setCurrent] = useState('');
  const [next, setNext] = useState('');
  const [confirm, setConfirm] = useState('');
  const [mismatch, setMismatch] = useState(false);
  const { run, busy, error } = useOperation(onExpired);
  function submit(event: FormEvent) {
    event.preventDefault();
    setMismatch(next !== confirm);
    if (next === confirm) void run(async token => {
      await changePassword(token, current, next);
      if (token === getAdminSecret()) onPasswordChanged();
    });
  }
  return <Dialog title="Đổi mật khẩu" close={close} busy={busy}>
    <form onSubmit={submit} className="space-y-4">
      <label className="block font-medium">Mật khẩu hiện tại
        <input type="password" required maxLength={128} autoComplete="current-password" className={input}
          value={current} onChange={e => setCurrent(e.target.value)} />
      </label>
      <label className="block font-medium">Mật khẩu mới
        <input type="password" required minLength={12} maxLength={128} autoComplete="new-password" className={input}
          value={next} onChange={e => setNext(e.target.value)} />
      </label>
      <label className="block font-medium">Nhập lại mật khẩu mới
        <input type="password" required minLength={12} maxLength={128} autoComplete="new-password" className={input}
          value={confirm} onChange={e => setConfirm(e.target.value)} />
      </label>
      <p className={muted}>Dùng từ 12 đến 128 ký tự. Đổi mật khẩu sẽ đăng xuất tất cả máy, bao gồm máy này.</p>
      <Feedback error={mismatch ? 'Hai mật khẩu mới chưa khớp.' : error} />
      <div className="flex flex-wrap justify-end gap-2">
        <button type="button" disabled={busy} onClick={close} className={secondary}>Hủy</button>
        <button type="submit" disabled={busy} className={primary}>{busy ? 'Đang cập nhật…' : 'Đổi và đăng xuất'}</button>
      </div>
    </form>
  </Dialog>;
}

function Reports({ onExpired, canUpdate }: Access & { canUpdate: boolean }) {
  const op = useOperation(onExpired);
  const [edit, setEdit] = useState<{ report: TeamReport; status: ReportStatus } | null>(null);
  const { data, error, loading } = useJournalRead('team-reports', readReports, onExpired, op.refresh, false);
  return <section className="space-y-4">
    <div className="flex flex-wrap items-center justify-between gap-2">
      <div><h1 className="text-2xl font-bold">Phản hồi người dùng</h1>
        <p className={'mt-1 text-sm ' + muted}>Tối đa 50 phản hồi gần nhất. Giờ Việt Nam.</p>
      </div>
      <button className={secondary} onClick={op.reload} disabled={loading}><RefreshCw className="size-4" />Làm mới</button>
    </div>
    <Feedback error={error} retry={op.reload} />
    {loading && !data && <Loading />}
    {data && !data.length && <p className={panel + ' p-6 text-sm'}>Chưa có phản hồi cần hiển thị.</p>}
    {data?.map(report => <article key={report.id} className={panel + ' flex flex-wrap items-start justify-between gap-4 p-5'}>
      <div className="min-w-0 flex-1 basis-72">
        <h2 className="break-words font-semibold">{report.title}</h2>
        <p className={'mt-1 text-xs ' + muted}>{[report.createdAt ? when(report.createdAt) : '', report.deviceModel].filter(Boolean).join(' · ')}</p>
        <p className="mt-3 break-words text-sm leading-6">{report.description}</p>
      </div>
      <label className="block min-w-0 text-sm font-medium">
        <span className="mb-1 block">Trạng thái</span>
        <select disabled={!canUpdate} value={report.status} className={input} onChange={e => {
          op.clear(); setEdit({ report, status: e.target.value as ReportStatus });
        }}>
          {(Object.keys(statusNames) as ReportStatus[]).map(status =>
            <option key={status} value={status}>{statusNames[status]}</option>)}
        </select>
      </label>
    </article>)}
    {edit && <Dialog title="Cập nhật phản hồi" busy={op.busy} close={() => setEdit(null)}>
      <p className="break-words"><strong>{edit.report.title}</strong></p>
      <p>Đổi từ “{statusNames[edit.report.status]}” sang “{statusNames[edit.status]}”?</p>
      <Feedback error={op.error} />
      <div className="flex flex-wrap justify-end gap-2">
        <button className={secondary} onClick={() => setEdit(null)} disabled={op.busy}>Hủy</button>
        <button className={primary} onClick={() => void op.run(async token => {
          await setReportStatus(token, edit.report, edit.status); setEdit(null);
        })} disabled={op.busy}>Cập nhật</button>
      </div>
    </Dialog>}
  </section>;
}

function Backups({ onExpired, canCreate }: Access & { canCreate: boolean }) {
  const op = useOperation(onExpired);
  const [confirm, setConfirm] = useState(false);
  const [created, setCreated] = useState(false);
  const [preview, setPreview] = useState<{ id: string; info: TeamPreview } | null>(null);
  const { data, error, loading } = useJournalRead('team-backups', readBackups, onExpired, op.refresh, false);
  return <section className="space-y-4">
    <div className="flex flex-wrap items-center justify-between gap-3">
      <div><h1 className="text-2xl font-bold">Sao lưu Firestore</h1>
        <p className={'mt-1 text-sm ' + muted}>Kiểm tra số lượng tài liệu và tính đầy đủ của bản sao lưu. Giờ Việt Nam.</p>
      </div>
      <div className="flex flex-wrap gap-2">
        <button className={secondary} aria-label="Tải lại bản sao lưu" onClick={op.reload} disabled={loading || op.busy}><RefreshCw className="size-4" /></button>
        {canCreate && <button className={primary} onClick={() => { op.clear(); setConfirm(true); }} disabled={op.busy}><Archive className="size-4" />Tạo bản sao lưu</button>}
      </div>
    </div>
    <Feedback error={error} retry={op.reload} />
    {!confirm && <Feedback error={op.error} />}
    {created && <p role="status" className="flex items-center gap-2 text-sm text-emerald-700 dark:text-emerald-300"><Check className="size-4" />Đã tạo bản sao lưu trên máy chủ.</p>}
    {loading && !data && <Loading />}
    {data && !data.length && <p className={panel + ' p-6 text-sm'}>Chưa có bản sao lưu.</p>}
    {data?.map(b => <article key={b.id} className={panel + ' flex flex-wrap items-center justify-between gap-4 p-5'}>
      <div className="min-w-0 flex-1 basis-60">
        <h2 className="break-all font-semibold">{b.id}</h2>
        <p className={'mt-1 text-sm ' + muted}>{Number.isFinite(Date.parse(b.timestamp)) ? when(Date.parse(b.timestamp)) : b.timestamp}
          {' · '}{b.docCount} tài liệu · {(b.sizeBytes / 1024).toLocaleString('vi-VN', { maximumFractionDigits: 1 })} KB</p>
      </div>
      <button className={secondary} disabled={op.busy} onClick={() => void op.run(async token => {
        setPreview(null); setCreated(false); setPreview({ id: b.id, info: await previewBackup(token, b.id) });
      })}>Kiểm tra</button>
      {preview?.id === b.id && <p role="status" className="w-full rounded-lg bg-indigo-50 p-3 text-sm text-indigo-900 dark:bg-indigo-950 dark:text-indigo-200">
        Đã kiểm tra {preview.info.totalDocuments} tài liệu. Có {preview.info.missingUid} hồ sơ thiếu UID.
      </p>}
    </article>)}
    {confirm && <Dialog title="Tạo bản sao lưu" close={() => setConfirm(false)} busy={op.busy}>
      <p>Máy chủ sẽ đọc dữ liệu từ Firestore và ghi một bản sao mới lên ổ đĩa. Máy chủ giữ tối đa 15 tệp và sẽ dọn tệp cũ nhất khi vượt giới hạn. Thao tác này có thể mất vài phút.</p>
      <p className={muted}>Mỗi tài khoản Vận hành được yêu cầu tạo tối đa hai lần trong 10 phút.</p>
      <Feedback error={op.error} />
      <div className="flex flex-wrap justify-end gap-2">
        <button className={secondary} onClick={() => setConfirm(false)} disabled={op.busy}>Hủy</button>
        <button className={primary} disabled={op.busy} onClick={() => void op.run(async token => {
          setCreated(false); await createBackup(token); setCreated(true); setConfirm(false);
        })}>{op.busy ? 'Đang sao lưu…' : 'Xác nhận tạo'}</button>
      </div>
    </Dialog>}
  </section>;
}
export default function TeamConsole({ onExpired, onLogout, onPasswordChanged }: ConsoleProps) {
  const [refresh, setRefresh] = useState(0);
  const [password, setPassword] = useState(false);
  const [tab, setTab] = useState<Tab>(() => window.location.pathname.replace(/\/+$/, '') === '/admin/admins' ? 'admins' : 'journal');
  const { data, error } = useJournalRead('team-self', readSelf, onExpired, refresh, true);
  const account = data?.account;
  const rights = account ? rightsOf(account) : [];
  useEffect(() => {
    document.documentElement.classList.toggle('dark', localStorage.getItem('zenhome_admin_theme') !== 'light');
  }, []);
  useEffect(() => {
    if (!account) return;
    if (tab === 'admins' && !account.canManageAdmins) { setTab('journal'); return; }
    const path = tab === 'admins' ? '/admin/admins' : '/admin/activity';
    if (window.location.pathname !== path) window.history.replaceState({}, '', path);
  }, [account, tab]);
  useEffect(() => {
    if (!data?.expiresAt) return;
    const remaining = Math.max(0, data.expiresAt - Date.now());
    const timer = window.setTimeout(onExpired, remaining);
    return () => window.clearTimeout(timer);
  }, [data?.expiresAt, onExpired]);
  const tabs = [
    { id: 'journal', label: 'Nhật ký', Icon: History, visible: true },
    { id: 'admins', label: 'Quản lý admin', Icon: ShieldCheck, visible: account?.canManageAdmins === true },
    { id: 'reports', label: 'Phản hồi', Icon: MessageSquare, visible: rights.includes('reports.read') },
    { id: 'backup', label: 'Sao lưu', Icon: Archive, visible: rights.includes('backups.read') },
  ] as const;
  return <div className="min-h-screen bg-slate-50 text-slate-900 dark:bg-slate-950 dark:text-slate-100">
    <header className="border-b border-slate-200 bg-white dark:border-slate-800 dark:bg-slate-900">
      <div className="mx-auto flex max-w-7xl flex-wrap items-center justify-between gap-4 px-4 py-4 sm:px-6">
        <div className="flex min-w-0 flex-wrap items-center gap-4">
          <div className="flex items-center gap-2 font-bold"><ShieldCheck aria-hidden className="size-6 text-indigo-500" />ZenHome</div>
          {account && <div className="min-w-0">
            <p className="break-words text-sm font-semibold">{account.displayName} · {adminRoles[account.role].label}{account.canManageAdmins && ' · Admin cấp cao'}</p>
            <p className={'mt-0.5 break-words text-xs ' + muted}>{account.username} · {data.machine} · Phiên #{data.sessionRef}</p>
            <p className={'mt-0.5 text-xs ' + muted}>Hết phiên lúc {when(data.expiresAt)} (giờ Việt Nam)</p>
          </div>}
        </div>
        <div className="flex flex-wrap gap-2">
          {account && <button className={secondary} onClick={() => setPassword(true)}><KeyRound className="size-4" />Đổi mật khẩu</button>}
          <button className={secondary} onClick={onLogout}><LogOut className="size-4" />Đăng xuất</button>
        </div>
      </div>
      {account && tabs.filter(t => t.visible).length > 1 && <nav className="mx-auto flex max-w-7xl flex-wrap gap-2 px-4 pb-4 sm:px-6" aria-label="Tác vụ quản trị">
        {tabs.filter(item => item.visible).map(({ id, label, Icon }) => <button key={id} className={tab === id ? primary : secondary}
          aria-pressed={tab === id} onClick={() => setTab(id)}><Icon className="size-4" />{label}</button>)}
      </nav>}
    </header>
    <main className="mx-auto max-w-7xl space-y-4 px-4 py-6 sm:px-6">
      <Feedback error={error} retry={() => setRefresh(n => n + 1)} />
      {!account && !error && <Loading />}
      {account?.canManageAdmins && tab === 'admins' && <AdminAccountsView onExpired={onExpired} manager={account} />}
      {account && tab === 'journal' && <AdminActivityView onExpired={onExpired} canReadLogs={rights.includes('logs')} />}
      {account && tab === 'reports' && rights.includes('reports.read') && <Reports onExpired={onExpired} canUpdate={rights.includes('reports.update')} />}
      {account && rights.includes('backups.read') && tab === 'backup' && <Backups onExpired={onExpired} canCreate={rights.includes('backups.create')} />}
    </main>
    {account && password && <PasswordDialog onExpired={onExpired} onPasswordChanged={onPasswordChanged} close={() => setPassword(false)} />}
  </div>;
}
