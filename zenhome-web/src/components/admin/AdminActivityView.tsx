import { useEffect, useRef, useState } from 'react';
import {
  AlertCircle, ArrowLeft, ArrowRight, Ban, BellRing, CheckCircle2, ChevronRight, CircleHelp, Clock3,
  Database, History, Monitor, Pause, Play, Radio, RefreshCw, Search, Server, ShieldAlert, Users, X,
} from 'lucide-react';
import {
  activityGroups, methods, roles, readAdminActivity, type ActivityFilter, type ActivityItem, type Outcome,
} from '../../services/adminActivity';
import { logLevels, readAlertTotals, readHealth, readServerLogs, type Health, type LogFilter } from '../../services/operations';
import { useJournalRead } from '../../hooks/useJournalRead';
import IntrusionPanel from './IntrusionPanel';

type View = 'activity' | 'server' | 'alerts';
type Props = { onExpired: () => void; canReadLogs?: boolean };
type FeedProps = Props & { days: ActivityFilter['days']; refresh: number; live: boolean; alerts: boolean };
const tabs = [
  { id: 'activity', title: 'Hoạt động', Icon: Users },
  { id: 'server', title: 'Log máy chủ', Icon: Server },
  { id: 'alerts', title: 'Cảnh báo', Icon: BellRing },
] as const;
const results = {
  total: { label: 'Tất cả', Icon: History, color: 'text-indigo-700 dark:text-indigo-300' },
  accepted: { label: 'Đã tiếp nhận', Icon: CheckCircle2, color: 'text-emerald-700 dark:text-emerald-300' },
  denied: { label: 'Bị từ chối', Icon: Ban, color: 'text-amber-700 dark:text-amber-300' },
  error: { label: 'Lỗi hoặc gián đoạn', Icon: AlertCircle, color: 'text-rose-700 dark:text-rose-300' },
};
const tint = {
  info: 'bg-sky-50 text-sky-800 dark:bg-sky-950/60 dark:text-sky-300',
  success: 'bg-emerald-50 text-emerald-800 dark:bg-emerald-950/50 dark:text-emerald-300',
  warn: 'bg-amber-50 text-amber-900 dark:bg-amber-950/60 dark:text-amber-200',
  error: 'bg-rose-50 text-rose-800 dark:bg-rose-950/60 dark:text-rose-200',
};
const surface = 'min-w-0 rounded-2xl border border-slate-200 bg-white dark:border-slate-800 dark:bg-slate-900';
const muted = 'text-slate-600 dark:text-slate-400';
const button = 'inline-flex shrink-0 items-center justify-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3 py-2 text-sm font-semibold hover:border-indigo-400 disabled:cursor-not-allowed disabled:opacity-45 dark:border-slate-700 dark:bg-slate-900';
const input = 'block w-full min-w-0 rounded-xl border border-slate-200 bg-white px-3 py-2.5 text-sm text-slate-900 focus:border-indigo-500 dark:border-slate-700 dark:bg-slate-900 dark:text-slate-100';
const day = new Intl.DateTimeFormat('vi-VN', { timeZone: 'Asia/Ho_Chi_Minh', day: '2-digit', month: '2-digit', year: 'numeric' });
const clock = new Intl.DateTimeFormat('vi-VN', { timeZone: 'Asia/Ho_Chi_Minh', hour: '2-digit', minute: '2-digit', second: '2-digit' });
const number = new Intl.NumberFormat('vi-VN');
const format = (n?: number) => n == null ? '—' : number.format(n);
const viewFromURL = (): View => window.location.hash === '#server' ? 'server' : window.location.hash === '#alerts' ? 'alerts' : 'activity';

function When({ time }: { time: number }) {
  return <time dateTime={new Date(time).toISOString()} className="flex flex-wrap items-baseline gap-x-2 text-xs tabular-nums lg:block">
    <span className="font-semibold tracking-wide text-slate-800 dark:text-slate-200 lg:block">{clock.format(time)}</span>
    <span className={muted}>{day.format(time)}</span>
  </time>;
}

function Message({ error, previous, retry }: { error: string; previous: boolean; retry: () => void }) {
  return <div role="alert" className={'flex flex-wrap items-center justify-between gap-2 rounded-xl px-4 py-3 text-sm ' + tint.error}>
    <span>{error} {previous && 'Đang hiển thị kết quả lần trước.'}</span>
    <button onClick={retry} className="font-semibold underline">Thử lại</button>
  </div>;
}

function Status({ data }: { data: Health }) {
  const starting = 'Đang khởi động';
  const items = [
    { Icon: Radio, label: 'MQTT', good: data.mqtt, detail: data.mqtt ? 'Đã kết nối' : 'Mất kết nối' },
    { Icon: Database, label: 'Firestore', good: data.firestore.ok, detail: data.firestore.ok ? 'Đã đọc lúc ' + clock.format(data.firestore.at) : 'Không đọc được' },
    { Icon: Clock3, label: 'Lịch tự động', good: data.cron === 'running', detail: data.cron === 'running' && data.lastRun
      ? 'Đã chạy lúc ' + clock.format(Date.parse(data.lastRun)) : data.cron === 'starting' ? starting : 'Chậm hơn 2 phút' },
    { Icon: Monitor, label: 'Phiên ứng dụng', good: data.sessions === 'live',
      detail: data.sessions === 'live' ? 'Đang đồng bộ' : data.sessions === 'starting' ? starting : 'Gián đoạn' },
  ];
  return <div aria-label="Trạng thái dịch vụ" className={'grid grid-cols-2 divide-slate-200 dark:divide-slate-800 md:grid-cols-4 md:divide-x ' + surface}>
    {items.map(({ Icon, label, good, detail }) => (
      <div className="flex min-w-0 items-start gap-2.5 p-3 lg:px-4" key={label}>
        <Icon className={'mt-0.5 hidden size-4 shrink-0 sm:block ' + (good ? 'text-teal-600 dark:text-teal-400' : 'text-amber-600 dark:text-amber-400')} aria-hidden />
        <div className="min-w-0 text-xs">
          <p className="flex items-center gap-1.5 font-semibold"><span className={'size-1.5 shrink-0 rounded-full ' + (good ? 'bg-teal-500' : 'bg-amber-500')} />{label}</p>
          <p className={'mt-1 tabular-nums ' + (good ? muted : 'font-semibold text-amber-800 dark:text-amber-300')}>{detail}</p>
        </div>
      </div>
    ))}
  </div>;
}

function Pager({ history, next, busy, set }: { history: number[]; next?: number | null; busy: boolean; set: (values: number[]) => void }) {
  if (!history.length && !next) return null;
  return <div className="flex flex-wrap items-center justify-between gap-2 border-t border-slate-100 p-3 dark:border-slate-800">
    <span className={'text-xs tabular-nums ' + muted}>Trang {history.length + 1}</span>
    <div className="flex gap-2">
      <button className={button} disabled={busy || !history.length} onClick={() => set(history.slice(0, -1))}><ArrowLeft className="size-4" />Mới hơn</button>
      <button className={button} disabled={busy || !next} onClick={() => next && set([...history, next])}>Cũ hơn<ArrowRight className="size-4" /></button>
    </div>
  </div>;
}

function Result({ item }: { item: ActivityItem }) {
  const { Icon, label, color } = results[item.outcome];
  const session = item.method === 'session' || item.method === 'git' || item.method === 'runtime';
  const socket = item.target === 'Socket.IO';
  const summary = session ? (item.outcome === 'error' ? 'Gián đoạn' : 'Ghi nhận') : item.status === null ? 'Gián đoạn' : item.outcome === 'error' ? 'Lỗi' : label;
  return <div className="flex flex-wrap items-center gap-x-2 gap-y-0.5 text-xs lg:block">
    <span className={'inline-flex items-center gap-1.5 font-semibold ' + color}><Icon className="size-3.5 shrink-0" aria-hidden />{summary}</span>
    {!session && <span className={'tabular-nums lg:block ' + muted}>
      {item.status === null ? '' : (socket ? 'Socket ' : 'HTTP ') + item.status + ' · '}{format(item.durationMs)} ms
    </span>}
  </div>;
}

function ActivityRows({ items }: { items: ActivityItem[] }) {
  return <table className="block w-full table-fixed text-left text-sm lg:table">
    <caption className="sr-only">Tên, máy, thời gian, thao tác và kết quả của tất cả thành viên</caption>
    <thead className={'sr-only bg-slate-50 text-xs lg:not-sr-only lg:table-header-group dark:bg-slate-800/70 ' + muted}>
      <tr>{['Thời gian', 'Người thực hiện', 'Máy', 'Thao tác', 'Kết quả'].map((v, i) =>
        <th key={v} scope="col" className={['w-[15%]', 'w-[22%]', 'w-[20%]', 'w-[24%]', 'w-[19%]'][i] + ' px-3 py-3 font-semibold'}>{v}</th>)}</tr>
    </thead>
    <tbody className="block lg:table-row-group">
      {items.map(item => <tr key={item.id} className="grid min-w-0 gap-2 border-t border-slate-100 p-3 align-top [overflow-wrap:anywhere] hover:bg-slate-50/70 lg:table-row lg:p-0 dark:border-slate-800 dark:hover:bg-slate-800/40">
        <td className="lg:px-3 lg:py-3.5"><When time={item.recordedAt} /></td>
        <td className="min-w-0 lg:px-3 lg:py-3.5">
          <div className="font-semibold">{item.name || 'Chưa xác định'}</div>
          <div className={'mt-0.5 text-xs ' + muted}>
            {roles[item.role ?? 'unknown']}{item.method && item.method !== 'unknown' && ' · ' + methods[item.method]}
          </div>
        </td>
        <td className={'min-w-0 lg:px-3 lg:py-3.5 ' + muted}>
          <span className="mr-1 text-xs font-semibold lg:hidden">Máy</span>{item.machine || 'Không rõ máy'}
        </td>
        <td className="min-w-0 lg:px-3 lg:py-3.5">
          <span className="font-medium">{item.label}</span>
          {item.target && item.target !== 'Socket.IO' && <div className={'mt-0.5 text-xs ' + muted}>{item.target}</div>}
          {item.attention && item.outcome === 'accepted' && <span className={'mt-1 flex w-fit items-center gap-1 rounded-md px-1.5 py-0.5 text-[11px] font-semibold ' + tint.warn}>
            <ShieldAlert className="size-3" />Cần chú ý</span>}
        </td>
        <td className="lg:px-3 lg:py-3.5"><Result item={item} /></td>
      </tr>)}
    </tbody>
  </table>;
}

const quickGroups = [
  ['security', 'Chống xâm nhập', '#security'],
  ['login', 'Đăng nhập', '#logins'],
  ['deployment', 'Đẩy mã và chạy', '#deployments'],
  ['query', 'Truy vấn', '#queries'],
] as const;
const initialGroup = () => quickGroups.find(([, , hash]) => hash === window.location.hash)?.[0];

function ActivityFeed({ onExpired, days, refresh, live, alerts }: FeedProps) {
  const [filter, setFilter] = useState<Omit<ActivityFilter, 'before' | 'days' | 'attention'>>(() => ({ group: initialGroup() }));
  const [term, setTerm] = useState('');
  const [history, setHistory] = useState<number[]>([]);
  const [retry, setRetry] = useState(0);
  useEffect(() => { setHistory(old => old.length ? [] : old); }, [refresh]);
  const title = useRef<HTMLHeadingElement>(null);
  const query = { ...filter, days, before: history[history.length - 1], attention: alerts };
  const { data, error, loading } = useJournalRead(JSON.stringify(query),
    (token, signal) => readAdminActivity(token, query, signal), onExpired, refresh + retry, live && !history.length);
  function change(next: Partial<ActivityFilter>) {
    if ('group' in next && !alerts) {
      const hash = quickGroups.find(([value]) => value === next.group)?.[2] ?? '#activity';
      window.history.replaceState({}, '', window.location.pathname + hash);
    }
    setHistory([]);
    setFilter(old => ({ ...old, ...next }));
  }
  useEffect(() => {
    if (term.trim() === (filter.search || '')) return;
    const timer = window.setTimeout(() => change({ search: term.trim() }), 350);
    return () => window.clearTimeout(timer);
  }, [term, filter.search]);
  useEffect(() => {
    const update = () => { setFilter({ group: initialGroup() }); setTerm(''); setHistory([]); };
    window.addEventListener('hashchange', update);
    return () => window.removeEventListener('hashchange', update);
  }, []);
  const reset = () => {
    setFilter({}); setTerm(''); setHistory([]);
    if (initialGroup()) window.history.replaceState({}, '', window.location.pathname + '#activity');
  };
  const active = filter.group || filter.role || filter.outcome || term;
  return <section className="min-w-0 space-y-3" aria-labelledby="people-heading">
    <div className="flex flex-wrap items-center justify-between gap-2">
      <h2 className="scroll-mt-4 font-bold outline-none" id="people-heading" tabIndex={-1} ref={title}>
        {alerts ? 'Thao tác cần chú ý' : filter.group === 'security' ? 'Sự kiện bảo mật' : 'Hoạt động của thành viên'}{data && <span className={'ml-2 text-sm font-normal ' + muted}>{format(data.counts.total)}</span>}
      </h2>
      <span className={'text-xs tabular-nums ' + muted} role="status">{loading ? 'Đang tải nhật ký…' : data && 'Cập nhật lúc ' + clock.format(data.asOf)}</span>
    </div>
    {!alerts && <nav aria-label="Lọc nhanh lịch sử" className="flex flex-wrap gap-2">
      {quickGroups.map(([group, title, hash]) => <a key={group} href={filter.group === group ? '#activity' : hash}
        aria-current={filter.group === group ? 'page' : undefined}
        onClick={event => {
          if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
          event.preventDefault();
          const target = filter.group === group ? '#activity' : hash;
          if (window.location.hash !== target) window.location.hash = target;
          else { setHistory([]); setTerm(''); setFilter(target === '#activity' ? {} : { group }); }
        }}
        className={button + (filter.group === group ? ' ring-2 ring-indigo-500' : '')}>{title}</a>)}
    </nav>}
    {filter.group === 'security' && (data?.defense
      ? <IntrusionPanel data={data.defense} onExpired={onExpired} stale={!!error}
          reload={() => { setHistory([]); setRetry(n => n + 1); }} />
      : !loading && !error && <p role="alert" className={'text-sm ' + muted}>Chưa có trạng thái bảo vệ từ máy chủ. Hãy tải lại.</p>)}
    {filter.group === 'deployment' && <p className={'text-xs leading-5 ' + muted}>
      {data?.deployment?.release && <strong className="mr-1.5">Đang chạy {data.deployment.release}.</strong>}
      {data?.deployment?.git === 'ready' ? 'Lần đẩy mã lấy từ Git trên máy này. Tên do người dùng Git cấu hình. Cập nhật mỗi 5 phút.'
        : data?.deployment?.git === 'disabled' ? 'Máy chủ chưa cấu hình nguồn Git. Chỉ có lịch sử chạy.'
        : data?.deployment?.git === 'unavailable' ? 'Không thể đồng bộ Git. Đang hiển thị nhật ký đã lưu.' : 'Đang kiểm tra nguồn Git.'}
      {data?.deployment?.runtime === 'unavailable' && ' Không đọc được một số bản ghi tiến trình.'}
    </p>}
    {filter.group === 'query' && <p className={'text-xs leading-5 ' + muted}>
      Các lần đọc tự động cùng loại trong một phiên được gộp theo khoảng 5 phút. Yêu cầu làm mới dữ liệu thủ công được ghi riêng.
    </p>}
    {alerts && <p className={'text-xs ' + muted}>Gồm các yêu cầu bị từ chối, lỗi, thao tác nhạy cảm và cảnh báo phiên đăng nhập.</p>}
    <div className="grid min-w-0 grid-cols-2 gap-2 xl:grid-cols-[minmax(14rem,1fr)_12rem_15rem_auto]">
      <label className="relative col-span-2 block min-w-0 xl:col-span-1">
        <span className="sr-only">Tìm tên, máy hoặc thao tác</span>
        <Search className={'absolute left-3 top-3 size-4 ' + muted} aria-hidden />
        <input className={input + ' pl-9 pr-8'} placeholder="Tìm tên, máy hoặc thao tác" type="text" maxLength={80}
          autoComplete="off" value={term} onChange={e => setTerm(e.target.value)} />
        {term && <button type="button" aria-label="Xóa tìm kiếm" onClick={() => setTerm('')} className="absolute right-2 top-2 p-1"><X className="size-4" /></button>}
      </label>
      <select aria-label="Vai trò" className={input} value={filter.role ?? ''}
        onChange={e => change({ role: (e.target.value || undefined) as ActivityFilter['role'] })}>
        <option value="">Tất cả vai trò</option>{Object.entries(roles).map(([key, name]) => <option key={key} value={key}>{name}</option>)}
      </select>
      <select aria-label="Nhóm thao tác" className={input} value={filter.group ?? ''}
        onChange={e => change({ group: (e.target.value || undefined) as ActivityFilter['group'] })}>
        <option value="">Tất cả nhóm thao tác</option>
        {Object.entries(activityGroups).map(([key, name]) => <option value={key} key={key}>{name}</option>)}
      </select>
      {active && <button className="justify-self-start px-2 text-sm font-semibold text-indigo-700 hover:underline dark:text-indigo-300" onClick={reset}>Đặt lại</button>}
    </div>
    <div role="group" aria-label="Lọc theo kết quả" className="grid grid-cols-2 gap-1.5 md:grid-cols-4">
      {(Object.keys(results) as (Outcome | 'total')[]).map(key => {
        const { label, Icon, color } = results[key];
        const selected = (filter.outcome ?? 'total') === key;
        return <button key={key} aria-pressed={selected}
          onClick={() => change({ outcome: key === 'total' ? undefined : key })}
          className={'flex min-w-0 flex-col justify-between gap-1 rounded-xl border px-3 py-2.5 text-left transition-colors ' +
            (selected ? 'border-indigo-500 bg-indigo-50 ring-1 ring-indigo-500 dark:bg-indigo-950/50' :
              'border-slate-200 bg-white hover:border-indigo-400 dark:border-slate-800 dark:bg-slate-900')}>
          <span className={'flex items-center gap-1.5 text-xs font-semibold ' + color}><Icon aria-hidden className="size-4 shrink-0" />{label}</span>
          <span className="text-base font-bold tabular-nums sm:text-xl">{format(data?.counts[key])}</span>
        </button>;
      })}
    </div>
    {error && <Message error={error} previous={!!data} retry={() => setRetry(n => n + 1)} />}
    {!!data?.missed && <p role="status" className={'rounded-xl p-3 text-sm ' + tint.warn}>
      Máy chủ chưa lưu được {format(data.missed)} sự kiện từ lúc khởi động. Nhật ký có thể thiếu.
    </p>}
    <div className={surface + ' overflow-hidden'} aria-busy={loading}>
      {data && data.items.length > 0 ? <ActivityRows items={data.items} /> :
        <p className={'p-6 text-center text-sm ' + muted}>{loading ? 'Đang mở nhật ký…' : error ? 'Chưa có dữ liệu.' :
          history.length ? 'Đã hết bản ghi trên trang này.' : alerts ? 'Chưa có cảnh báo phù hợp.' : 'Chưa có hoạt động phù hợp với bộ lọc.'}</p>}
      <Pager history={history} next={data?.nextBefore} busy={loading} set={values => {
        setHistory(values); title.current?.focus({ preventScroll: true }); title.current?.scrollIntoView({ block: 'start' });
      }} />
    </div>
  </section>;
}

function ServerFeed({ onExpired, days, refresh, live, alerts }: FeedProps) {
  const [level, setLevel] = useState<LogFilter['level']>(alerts ? 'attention' : undefined);
  const [history, setHistory] = useState<number[]>([]);
  const [retry, setRetry] = useState(0);
  useEffect(() => { setHistory(old => old.length ? [] : old); }, [refresh]);
  const title = useRef<HTMLHeadingElement>(null);
  const query = { days, level, before: history[history.length - 1] };
  const { data, loading, error } = useJournalRead(JSON.stringify(query),
    (token, signal) => readServerLogs(token, query, signal), onExpired, refresh + retry, live && !history.length);
  const count = data && (alerts ? data.counts.warn + data.counts.error : data.counts.total);
  const choices: LogFilter['level'][] = alerts ? ['attention', 'warn', 'error'] : [undefined, 'info', 'success', 'warn', 'error'];
  return <section className="min-w-0 space-y-3" aria-labelledby="server-heading">
    <div className="flex flex-wrap items-center justify-between gap-2">
      <h2 ref={title} id="server-heading" className="scroll-mt-4 font-bold outline-none" tabIndex={-1}>
        {alerts ? 'Cảnh báo và lỗi máy chủ' : 'Nhật ký máy chủ'}
        {data && <span className={'ml-2 text-sm font-normal ' + muted}>{format(count)}</span>}
      </h2>
      <span role="status" className={'text-xs tabular-nums ' + muted}>{loading ? 'Đang tải log…' : data && 'Cập nhật lúc ' + clock.format(data.asOf)}</span>
    </div>
    <div role="group" aria-label="Mức độ log" className="flex flex-wrap gap-1.5">
      {choices.map(value => {
        const all = !value || value === 'attention';
        return <button key={value || 'all'} aria-pressed={level === value} onClick={() => { setLevel(value); setHistory([]); }}
          className={'inline-flex items-center gap-1.5 rounded-lg border px-2.5 py-2 text-xs font-semibold ' +
            (level === value ? 'border-indigo-500 bg-indigo-50 text-indigo-800 dark:bg-indigo-950 dark:text-indigo-200'
              : 'border-slate-200 hover:border-indigo-400 dark:border-slate-700 ' + muted)}>
          {all ? 'Tất cả' : logLevels[value]}<span className="tabular-nums">{format(all ? count : data?.counts[value])}</span>
        </button>;
      })}
    </div>
    {error && <Message error={error} previous={!!data} retry={() => setRetry(n => n + 1)} />}
    <div className={surface + ' overflow-hidden'} aria-busy={loading}>
      {data && data.items.length > 0 ? <ol className="divide-y divide-slate-100 dark:divide-slate-800">
        {data.items.map(item => <li key={item.id} className="grid min-w-0 items-start gap-x-3 gap-y-2 px-3.5 py-3 text-sm hover:bg-slate-50/70 md:grid-cols-[6.25rem_6.5rem_minmax(0,1fr)] dark:hover:bg-slate-800/40">
          <When time={item.recordedAt} />
          <span className={'w-fit rounded-md px-2 py-1 text-xs font-semibold ' + tint[item.level]}>{logLevels[item.level]}</span>
          <div className="min-w-0 [overflow-wrap:anywhere]">
            <span className={'mr-2 font-mono text-xs font-semibold ' + muted}>{item.tag}</span>
            <span className="leading-6">{item.message}</span>
          </div>
        </li>)}
      </ol> : <p className={'p-6 text-center text-sm ' + muted}>{loading ? 'Đang đọc máy chủ…' : error ? 'Chưa có dữ liệu.' : 'Chưa có bản ghi phù hợp.'}</p>}
      <Pager history={history} next={data?.nextBefore} busy={loading} set={values => {
        setHistory(values); title.current?.focus({ preventScroll: true }); title.current?.scrollIntoView({ block: 'start' });
      }} />
    </div>
  </section>;
}

export default function AdminActivityView({ onExpired, canReadLogs = true }: Props) {
  const [requested, setView] = useState<View>(viewFromURL);
  const view = !canReadLogs && requested === 'server' ? 'activity' : requested;
  const [days, setDays] = useState<ActivityFilter['days']>(7);
  const [live, setLive] = useState(true);
  const [refresh, setRefresh] = useState(0);
  const [alertFeed, setAlertFeed] = useState<'people' | 'server'>('people');
  const health = useJournalRead('health', readHealth, onExpired, refresh, live);
  const totals = useJournalRead('counts-' + days, (token, signal) => readAlertTotals(token, signal, days), onExpired, refresh, live);
  const counts = totals.error ? undefined : totals.data;
  const alerts = view === 'alerts';
  const props = { onExpired, days, refresh, live, alerts };
  const reload = () => setRefresh(n => n + 1);
  useEffect(() => {
    const update = () => setView(viewFromURL());
    window.addEventListener('hashchange', update);
    return () => window.removeEventListener('hashchange', update);
  }, []);
  const issue = health.data && (!health.data.mqtt || !health.data.firestore.ok || health.data.cron === 'late' || health.data.sessions === 'unavailable');
  return (
    <section aria-labelledby="activity-heading" className="mx-auto min-w-0 max-w-[1480px] space-y-4 text-slate-900 dark:text-slate-100">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 id="activity-heading" className="text-xl font-bold tracking-tight sm:text-2xl">Nhật ký quản trị</h1>
          <p className={'mt-1 text-xs ' + muted}>Giờ Việt Nam · {live ? 'Cập nhật mỗi 15 giây trên trang đầu' : 'Đã tạm dừng cập nhật'}</p>
        </div>
        <div className="flex max-w-full flex-wrap items-center gap-2">
          <select aria-label="Khoảng thời gian" className={input.replace('w-full', 'w-auto') + ' max-w-full py-2'} value={days} onChange={e => setDays(Number(e.target.value) as ActivityFilter['days'])}>
            <option value={1}>24 giờ qua</option><option value={7}>7 ngày qua</option><option value={30}>30 ngày qua</option>
          </select>
          <button onClick={() => setLive(!live)} className={button} title={live ? 'Tạm dừng cập nhật' : 'Tiếp tục cập nhật'} aria-label={live ? 'Tạm dừng cập nhật' : 'Tiếp tục cập nhật'}>
            {live ? <Pause className="size-4" /> : <Play className="size-4" />}
          </button>
          <button onClick={reload} className={button} disabled={health.loading} aria-label="Làm mới" title="Làm mới">
            <RefreshCw className={'size-4 ' + (health.loading ? 'animate-spin' : '')} /><span className="hidden sm:inline">Làm mới</span>
          </button>
        </div>
      </div>
      {health.error ? <Message error={health.error} previous={false} retry={reload} /> :
        health.data ? <Status data={health.data} /> : <p className={'text-sm ' + muted}>Đang kiểm tra các dịch vụ…</p>}
      {issue && !health.error && <div role="alert" className={'flex flex-wrap items-center justify-between gap-2 rounded-xl px-3 py-2.5 text-sm ' + tint.warn}>
        <span className="flex items-center gap-2"><ShieldAlert className="size-4 shrink-0" />Có dịch vụ đang gián đoạn hoặc chạy chậm.</span>
        <button onClick={() => { setAlertFeed(canReadLogs ? 'server' : 'people'); window.location.hash = 'alerts'; setView('alerts'); }}
          className="inline-flex items-center gap-1 font-semibold underline">Xem cảnh báo<ChevronRight className="size-4" /></button>
      </div>}
      {!!counts?.activeHolds && window.location.hash !== '#security' && <div role="alert"
        className={'flex flex-wrap items-center justify-between gap-2 rounded-xl px-3 py-2.5 text-sm ' + tint.warn}>
        <span className="flex items-center gap-2"><ShieldAlert className="size-4 shrink-0" />Đang áp dụng {format(counts.activeHolds)} giới hạn truy cập tạm thời.</span>
        <a href="#security" className="inline-flex items-center gap-1 font-semibold underline">Xem sự kiện bảo mật<ChevronRight className="size-4" /></a>
      </div>}
      <nav aria-label="Loại nhật ký" className="grid grid-cols-3 gap-1 border-b border-slate-200 sm:flex sm:gap-4 dark:border-slate-800">
        {tabs.filter(tab => canReadLogs || tab.id !== 'server').map(({ id, title, Icon }) => <a key={id} href={'#' + id} aria-current={view === id ? 'page' : undefined}
          className={'flex min-w-0 flex-col items-center justify-center gap-1 border-b-2 px-0.5 pb-2.5 pt-1 text-center text-xs font-semibold sm:flex-row sm:gap-2 sm:px-2 sm:text-sm ' +
            (view === id ? 'border-indigo-500 text-indigo-700 dark:text-indigo-300' : 'border-transparent hover:border-slate-400 ' + muted)}>
          <Icon aria-hidden className="size-4 shrink-0" /><span>{title}
            {id === 'alerts' && !!counts?.total && <span aria-hidden className={'ml-1 rounded-full px-1.5 py-0.5 text-[10px] font-bold ' + tint.warn}>{format(counts.total)}</span>}
          </span>
        </a>)}
      </nav>
      {alerts && canReadLogs && <div role="group" aria-label="Nguồn cảnh báo" className="flex flex-wrap gap-2">
        {(['people', 'server'] as const).map(source => <button key={source} aria-pressed={alertFeed === source} onClick={() => setAlertFeed(source)}
          className={button + (alertFeed === source ? ' ring-2 ring-indigo-500' : '')}>{source === 'people' ? 'Thành viên' : 'Máy chủ'}
            {counts && <span aria-hidden className="text-xs tabular-nums">{format(counts[source])}</span>}</button>)}
      </div>}
      {canReadLogs && (view === 'server' || (alerts && alertFeed === 'server'))
        ? <ServerFeed key={view + days} {...props} /> : <ActivityFeed key={view + days} {...props} />}
      <div className={'flex items-start gap-2 text-xs leading-5 ' + muted}>
        <CircleHelp className="mt-0.5 size-4 shrink-0" aria-hidden />
        <p>{view === 'server' || (alerts && alertFeed === 'server')
          ? 'Log được đọc từ SQLite của máy chủ. Mức cảnh báo phản ánh từng sự kiện tại thời điểm ghi nhận.'
          : 'Máy được nhận diện từ phiên ứng dụng, Passkey hoặc trình duyệt. Tên tự khai không xác minh danh tính. “Đã tiếp nhận” cho biết máy chủ đã nhận yêu cầu. Thiết bị có thể chưa thực hiện xong. Lưu tối đa 10.000 hoạt động trong 30 ngày.'}</p>
      </div>
    </section>
  );
}
