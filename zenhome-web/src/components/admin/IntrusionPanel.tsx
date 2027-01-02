import { useState } from 'react';
import { LockKeyholeOpen, ShieldCheck, ShieldAlert } from 'lucide-react';
import { getAdminSecret } from '../../services/backupServerService';
import { releaseHold, type DefenseStatus, type TemporaryHold } from '../../services/intrusion';
import { Dialog, Feedback, muted, panel, primary, secondary, when } from './AccountControls';

type Props = { data: DefenseStatus; onExpired: () => void; reload: () => void; stale: boolean };
const number = (value: number) => value.toLocaleString('vi-VN');

export default function IntrusionPanel({ data, onExpired, reload, stale }: Props) {
  const [choice, setChoice] = useState<TemporaryHold | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const Icon = data.active ? ShieldAlert : ShieldCheck;
  async function release() {
    if (busy || !choice || stale || !data.canRelease) return;
    const token = getAdminSecret();
    if (!token) { onExpired(); return; }
    setBusy(true); setError(''); setNotice('');
    try {
      const result = await releaseHold(token, choice);
      if (token !== getAdminSecret()) return;
      if (result === 'expired') { onExpired(); return; }
      if (result === 'cancelled') { setError('Đã hủy xác thực. Giới hạn vẫn được giữ.'); return; }
      setNotice(result === 'changed' ? 'Giới hạn đã thay đổi. Đang tải lại danh sách.' : 'Đã gỡ giới hạn cho ' + choice.ref + '.');
      setChoice(null);
      reload();
    } catch {
      setError('Chưa xác nhận được kết quả. Hãy tải lại và kiểm tra nhật ký trước khi thử lại.');
    } finally { setBusy(false); }
  }
  const cards = [
    ['Đang giới hạn', data.active], ['Lượt chạm bẫy', data.traps],
    ['Yêu cầu bị chặn', data.stopped], ['Đã gỡ thủ công', data.released],
  ] as const;
  return <section className={panel + ' space-y-4 p-4 sm:p-5'} aria-labelledby="defense-heading">
    <div className="flex flex-wrap items-start justify-between gap-3">
      <div className="flex min-w-0 items-start gap-3">
        <div className={'grid size-10 shrink-0 place-items-center rounded-xl ' + (data.active
          ? 'bg-amber-100 text-amber-800 dark:bg-amber-950 dark:text-amber-300'
          : 'bg-emerald-50 text-emerald-700 dark:bg-emerald-950 dark:text-emerald-300')}>
          <Icon className="size-5" aria-hidden />
        </div>
        <div className="min-w-0">
          <h3 id="defense-heading" className="font-bold">Chống xâm nhập</h3>
          <p className={'mt-1 text-xs leading-5 ' + muted}>Số liệu từ khi khởi động lúc {when(data.startedAt)}. Lịch sử bên dưới theo khoảng thời gian đã chọn.</p>
        </div>
      </div>
      <p className={'inline-flex items-center gap-2 text-xs font-semibold ' + muted}>
        <span className={'size-2 rounded-full ' + (stale ? 'bg-amber-500' : 'bg-emerald-500')} />
        {stale ? 'Dữ liệu lần trước' : 'Đang giám sát'}
      </p>
    </div>
    <div className="grid grid-cols-2 gap-2 sm:grid-cols-4">
      {cards.map(([label, value]) => <div key={label} className="rounded-xl bg-slate-50 px-3 py-3 dark:bg-slate-800">
        <p className={'text-xs font-medium ' + muted}>{label}</p>
        <p className="mt-1 text-xl font-bold tabular-nums">{number(value)}</p>
      </div>)}
    </div>
    {notice && <p role="status" className="text-sm font-medium">{notice}</p>}
    {data.capacityDrops > 0 && <p role="alert" className="text-sm font-medium text-amber-800 dark:text-amber-300">Đã đầy bộ nhớ theo dõi. Có {number(data.capacityDrops)} lượt chưa được tính điểm.</p>}
    {data.holds.length ? <div className="divide-y divide-slate-200 dark:divide-slate-800">
      {data.holds.map(item => <div key={item.ref} className="flex flex-wrap items-center justify-between gap-3 py-3 text-sm">
        <div className="min-w-0">
          <p className="font-semibold">{item.scope === 'login' ? 'Đăng nhập mới' : 'Phiên quản trị'} · <span className="break-all font-mono">{item.ref}</span></p>
          <p className={'mt-1 text-xs ' + muted}>Tự mở lúc {when(item.until)} · Đã chặn {number(item.stopped)} yêu cầu</p>
        </div>
        {data.canRelease && <button className={secondary} disabled={busy || stale} onClick={() => { setChoice(item); setError(''); setNotice(''); }}>
          <LockKeyholeOpen className="size-4" aria-hidden />Gỡ giới hạn
        </button>}
      </div>)}
      {data.active > data.holds.length && <p className={'pt-3 text-xs ' + muted}>Hiển thị 50 giới hạn sắp hết hạn nhất.</p>}
    </div> : <p className="text-sm">Hiện không có nguồn hay phiên nào bị giới hạn.</p>}
    <details className={'text-xs leading-5 ' + muted}>
      <summary className="cursor-pointer font-semibold text-indigo-700 dark:text-indigo-300">Cách phát hiện và xử lý</summary>
      <div className="mt-2 space-y-1">
        <p>Máy chủ ghi nhận bẫy, nhiều lần đăng nhập sai, xác nhận sai hoặc truy cập ngoài quyền. Một lần chạm bẫy chỉ tạo cảnh báo.</p>
        <p>Chạm bẫy hoặc dùng tên dành riêng cộng {data.policy.weights.decoy} điểm. Đăng nhập sai hoặc vượt quyền cộng {data.policy.weights.login} điểm. Xác nhận không hợp lệ cộng {data.policy.weights.proof} điểm.</p>
        <p>Đủ {data.policy.threshold} điểm trong {data.policy.windowMs / 60000} phút sẽ tạm giới hạn đăng nhập từ nguồn đó hoặc thao tác của riêng phiên vi phạm trong {data.policy.remoteMs / 60000} phút. Đăng nhập từ máy chủ chỉ bị giới hạn {data.policy.localMs / 1000} giây.</p>
        <p>Chỉ chủ hệ thống được gỡ sớm. Nhật ký dùng mã tham chiếu tạm, không lưu địa chỉ IP, mật khẩu hay mã phiên. Nhiều máy chung mạng có thể có cùng mã tham chiếu.</p>
        <p>Đã áp dụng {number(data.restrictions)} lượt giới hạn. Đã gộp hoặc giảm ghi {number(data.suppressed)} thông báo lặp.</p>
      </div>
    </details>
    {choice && <Dialog title="Gỡ giới hạn truy cập" busy={busy} close={() => setChoice(null)}>
      <p>Đối chiếu mã <strong className="break-all font-mono">{choice.ref}</strong> trong nhật ký. Giới hạn này tự hết lúc {when(choice.until)}.</p>
      <p className={muted}>Sau khi gỡ, các bước đăng nhập, phân quyền và xác thực thao tác vẫn được áp dụng.</p>
      <Feedback error={error} />
      <div className="flex flex-wrap justify-end gap-2">
        <button type="button" disabled={busy} className={secondary} onClick={() => setChoice(null)}>Hủy</button>
        <button type="button" className={primary} onClick={() => void release()} disabled={busy || stale}>{busy ? 'Đang xác nhận…' : 'Xác nhận gỡ'}</button>
      </div>
    </Dialog>}
  </section>;
}
