import { useEffect, useRef, useState } from 'react';
import {
  AlertCircle, ArrowLeft, ArrowRight, Ban, CheckCircle2, History, Info, RefreshCw, TriangleAlert,
} from 'lucide-react';
import {
  activityGroups, ActivityReadError, readAdminActivity, type ActivityFilter, type ActivityPage, type Outcome,
} from '../../services/adminActivity';
import { getAdminSecret } from '../../services/backupServerService';

const dateTime = new Intl.DateTimeFormat('vi-VN', {
  timeZone: 'Asia/Ho_Chi_Minh', hour: '2-digit', minute: '2-digit', second: '2-digit',
  day: '2-digit', month: '2-digit', year: 'numeric',
});
const number = new Intl.NumberFormat('vi-VN');
const results = {
  total: { label: 'Tất cả', Icon: History, color: 'text-indigo-700 dark:text-indigo-300' },
  accepted: { label: 'Đã tiếp nhận', Icon: CheckCircle2, color: 'text-emerald-700 dark:text-emerald-300' },
  denied: { label: 'Bị từ chối', Icon: Ban, color: 'text-amber-700 dark:text-amber-300' },
  error: { label: 'Lỗi hoặc gián đoạn', Icon: AlertCircle, color: 'text-rose-700 dark:text-rose-300' },
};
const button = 'inline-flex items-center justify-center gap-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900 px-3 py-2 text-sm font-semibold hover:border-indigo-400 disabled:opacity-50 disabled:cursor-not-allowed';
const select = 'mt-1 w-full min-w-0 rounded-xl px-3 py-2 text-sm font-medium border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900 text-slate-900 dark:text-slate-100';

interface Selection extends Omit<ActivityFilter, 'before'> { cursors: number[] }
const defaults: Selection = { days: 7, cursors: [] };

export default function AdminActivityView({ onExpired }: { onExpired: () => void }) {
  const [selection, setSelection] = useState<Selection>(defaults);
  const [page, setPage] = useState<ActivityPage | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [reload, setReload] = useState(0);
  const title = useRef<HTMLHeadingElement>(null);
  const { days, group, outcome, cursors } = selection;

  useEffect(() => {
    const token = getAdminSecret();
    if (!token) { onExpired(); return; }
    const controller = new AbortController();
    let active = true;
    const timer = window.setTimeout(() => controller.abort(), 12_000);
    const current = () => active && getAdminSecret() === token;
    setLoading(true);
    setError('');
    void readAdminActivity(token, { days, group, outcome, before: cursors[cursors.length - 1] }, controller.signal)
      .then(data => {
        if (current() && !controller.signal.aborted) setPage(data);
      })
      .catch(reason => {
        if (!current()) return;
        if (reason instanceof ActivityReadError && reason.status === 401) { onExpired(); return; }
        if (reason instanceof ActivityReadError && reason.status === 403) setPage(null);
        setError(controller.signal.aborted ? 'Máy chủ chưa phản hồi sau 12 giây. Hãy thử lại.'
          : reason instanceof ActivityReadError ? reason.message : 'Không kết nối được với máy chủ. Hãy thử lại.');
      })
      .finally(() => {
        window.clearTimeout(timer);
        if (current()) setLoading(false);
      });
    return () => {
      active = false;
      window.clearTimeout(timer);
      controller.abort();
    };
  }, [days, group, outcome, cursors, reload, onExpired]);

  function change(next: Partial<Selection>, scroll = false) {
    setPage(null);
    setError('');
    setLoading(true);
    setSelection({ ...selection, cursors: [], ...next });
    if (scroll) {
      title.current?.focus({ preventScroll: true });
      title.current?.scrollIntoView({ block: 'start' });
    }
  }

  const refresh = () => cursors.length ? change({}) : setReload(value => value + 1);

  return (
    <section aria-labelledby="activity-heading" className="space-y-5 text-slate-900 dark:text-slate-100">
      <div className="grid grid-cols-[1fr_auto] items-center gap-x-2 gap-y-1">
        <h1 id="activity-heading" ref={title} tabIndex={-1} className="scroll-mt-6 text-xl font-bold tracking-tight outline-none sm:text-2xl">
          Nhật ký quản trị
        </h1>
        <button onClick={refresh} disabled={loading} aria-label="Làm mới" title="Làm mới" className={button}>
          <RefreshCw aria-hidden className={`size-4 text-indigo-600 dark:text-indigo-400 ${loading ? 'animate-spin' : ''}`} />
          <span className="hidden sm:inline">Làm mới</span>
        </button>
        <p className="col-span-2 text-sm text-slate-600 dark:text-slate-400">
          Lịch sử yêu cầu trên máy chủ này, theo giờ Việt Nam.
        </p>
      </div>

      <div className="flex flex-wrap items-end gap-3">
        <label className="w-full sm:w-44 text-xs font-semibold text-slate-600 dark:text-slate-400">
          Khoảng thời gian
          <select value={days} onChange={event => change({ days: Number(event.target.value) as Selection['days'] })} className={select}>
            <option value={1}>24 giờ qua</option>
            <option value={7}>7 ngày qua</option>
            <option value={30}>30 ngày qua</option>
          </select>
        </label>
        <label className="w-full sm:w-64 text-xs font-semibold text-slate-600 dark:text-slate-400">
          Nhóm thao tác
          <select value={group ?? ''} onChange={event => change({ group: (event.target.value || undefined) as Selection['group'] })} className={select}>
            <option value="">Tất cả nhóm</option>
            {Object.entries(activityGroups).map(([key, name]) => <option key={key} value={key}>{name}</option>)}
          </select>
        </label>
        {(group || outcome || days !== 7) && (
          <button onClick={() => change({ days: 7, group: undefined, outcome: undefined })}
            className="px-2 py-2 text-sm font-semibold text-indigo-700 hover:underline dark:text-indigo-300">Đặt lại</button>
        )}
      </div>

      <div role="group" aria-label="Lọc theo kết quả" className="grid grid-cols-2 gap-2 sm:gap-3 lg:grid-cols-4">
        {(Object.keys(results) as (Outcome | 'total')[]).map(key => {
          const { label, Icon, color } = results[key];
          const selected = (outcome ?? 'total') === key;
          return (
            <button key={key} aria-pressed={selected} onClick={() => change({ outcome: key === 'total' ? undefined : key })}
              className={`flex flex-col justify-between gap-2 rounded-2xl border p-3 text-left transition-colors sm:p-4 ${selected
                ? 'border-indigo-500 bg-indigo-50 dark:bg-indigo-950/50 ring-1 ring-indigo-500'
                : 'border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900 hover:border-indigo-400'}`}>
              <span className={`flex items-center gap-2 text-xs font-semibold sm:text-sm ${color}`}>
                <Icon className="size-4 shrink-0" aria-hidden />{label}
              </span>
              <span className="text-2xl font-bold tracking-tight tabular-nums">{page ? number.format(page.counts[key]) : '—'}</span>
            </button>
          );
        })}
      </div>

      {error && (
        <div role="alert" className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-rose-300 bg-rose-50 p-4 text-sm text-rose-800 dark:border-rose-900 dark:bg-rose-950/30 dark:text-rose-200">
          <span>{error} {page && 'Đang hiển thị kết quả lần trước.'}</span>
          <button className="font-semibold underline" onClick={() => setReload(value => value + 1)}>Thử lại</button>
        </div>
      )}
      {!!page?.missed && (
        <p role="status" className="flex items-start gap-2 rounded-xl bg-amber-50 p-3 text-sm text-amber-900 dark:bg-amber-950/50 dark:text-amber-200">
          <TriangleAlert className="size-4 mt-0.5 shrink-0" aria-hidden />
          Máy chủ không ghi được {number.format(page.missed)} sự kiện từ lần khởi động gần nhất. Lịch sử có thể thiếu.
        </p>
      )}

      <div aria-busy={loading} className="overflow-hidden rounded-2xl border border-slate-200 bg-white dark:border-slate-800 dark:bg-slate-900">
        <div className="flex flex-wrap items-center justify-between gap-2 p-4">
          <h2 className="font-semibold">Hoạt động gần đây</h2>
          <span role="status" className="text-xs text-slate-600 dark:text-slate-400">
            {loading ? 'Đang tải nhật ký…' : page ? 'Cập nhật lúc ' + dateTime.format(page.asOf) : 'Chưa có dữ liệu'}
          </span>
        </div>
        {page && page.items.length > 0 ? (
          <table className="block w-full text-left text-sm md:table">
            <caption className="sr-only">Yêu cầu quản trị theo thứ tự mới nhất trước</caption>
            <thead className="sr-only md:not-sr-only md:table-header-group bg-slate-50 text-xs text-slate-600 dark:bg-slate-800/70 dark:text-slate-300">
              <tr>{['Thời gian', 'Thao tác', 'Kết quả', 'HTTP', 'Thời lượng'].map(name =>
                <th key={name} scope="col" className="px-4 py-3 font-semibold">{name}</th>)}</tr>
            </thead>
            <tbody className="block md:table-row-group">
              {page.items.map(item => {
                const { Icon, color, label } = results[item.outcome];
                return (
                  <tr key={item.id} className="flex flex-wrap items-center gap-x-4 gap-y-2 border-t border-slate-100 px-4 py-3 dark:border-slate-800 md:table-row md:p-0">
                    <td className="w-full text-xs text-slate-600 tabular-nums dark:text-slate-400 md:w-auto md:px-4 md:py-3">
                      <time dateTime={new Date(item.recordedAt).toISOString()}>{dateTime.format(item.recordedAt)}</time>
                    </td>
                    <td className="w-full font-semibold md:w-auto md:px-4 md:py-3">{item.label}</td>
                    <td className="md:px-4 md:py-3">
                      <span className={`inline-flex items-center gap-1.5 text-xs font-semibold ${color}`}>
                        <Icon className="size-3.5 shrink-0" aria-hidden />
                        {item.status === null ? 'Gián đoạn' : item.outcome === 'error' ? 'Lỗi' : label}
                      </span>
                    </td>
                    <td className="text-xs tabular-nums md:px-4 md:py-3"><span className="md:hidden">HTTP </span>{item.status ?? '—'}</td>
                    <td className="text-xs tabular-nums text-slate-600 dark:text-slate-400 md:px-4 md:py-3">{number.format(item.durationMs)} ms</td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        ) : !loading && !error && (
          <p className="border-t border-slate-100 px-4 py-10 text-center text-sm text-slate-600 dark:border-slate-800 dark:text-slate-400">
            {cursors.length ? 'Không còn bản ghi trên trang này.' : 'Chưa có hoạt động phù hợp với bộ lọc.'}
          </p>
        )}
        {(!!cursors.length || !!page?.nextBefore) && (
          <div className="flex flex-wrap items-center justify-between gap-2 border-t border-slate-100 p-4 dark:border-slate-800">
            <span className="text-sm tabular-nums">Trang {cursors.length + 1}</span>
            <div className="flex flex-wrap gap-2">
              <button className={button} disabled={loading || !cursors.length} onClick={() => change({ cursors: cursors.slice(0, -1) }, true)}>
                <ArrowLeft className="size-4" aria-hidden />Mới hơn
              </button>
              <button className={button} disabled={loading || !page?.nextBefore}
                onClick={() => page?.nextBefore && change({ cursors: [...cursors, page.nextBefore] }, true)}>
                Cũ hơn<ArrowRight className="size-4" aria-hidden />
              </button>
            </div>
          </div>
        )}
      </div>
      <p className="flex gap-2 text-xs leading-5 text-slate-600 dark:text-slate-400">
        <Info aria-hidden className="mt-0.5 size-4 shrink-0" />
        “Đã tiếp nhận” nghĩa là API đã trả về mã 2xx. Tác vụ nền có thể vẫn đang chạy.
        Máy chủ lưu tối đa 10.000 sự kiện trong 30 ngày.
      </p>
    </section>
  );
}
