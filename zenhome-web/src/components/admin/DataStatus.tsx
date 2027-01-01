import { AlertCircle, Database, RefreshCw } from 'lucide-react';
import type { DataSource } from '../../services/dashboardRead';

interface DataStatusProps {
  source: DataSource;
  loading: boolean;
  error: string | null;
  warning: string;
  lastSync: string;
  homes: number;
  devices: number;
  documents: number;
  onCheck: () => void;
}

export function DataStatus({ source, loading, error, warning, lastSync, homes, devices, documents, onCheck }: DataStatusProps) {
  const label = source === 'emulator' ? 'Firestore · Giả lập cục bộ'
    : source === 'cloud' ? 'Firestore · Đám mây' : 'Firestore';
  const empty = Boolean(lastSync) && !homes && !documents;
  const problem = error || warning;
  const summary = loading ? 'Đang kiểm tra dữ liệu…'
    : error ? error
    : warning ? warning
    : empty ? 'Đã kết nối. Chưa có nhà hoặc tài liệu để hiển thị.'
    : lastSync ? 'Đã đọc dữ liệu' : 'Chưa có kết quả kiểm tra';
  const Icon = problem ? AlertCircle : Database;
  return (
    <section aria-label="Kiểm tra kết nối dữ liệu"
      className="mb-4 mx-auto flex max-w-7xl flex-wrap items-center justify-between gap-3 rounded-2xl border border-slate-200 bg-white px-4 py-3 dark:border-slate-800 dark:bg-slate-900">
      <div className="flex min-w-0 flex-1 items-start gap-3">
        <Icon className={`mt-0.5 h-5 w-5 shrink-0 ${problem ? 'text-amber-500' : 'text-indigo-500'}`} />
        <div role={error ? 'alert' : 'status'} aria-live="polite" className="min-w-0 space-y-1 text-xs">
          <div className="flex flex-wrap items-center gap-x-3 gap-y-1">
            <strong className="text-sm">{label}</strong>
            <span className={problem ? 'text-amber-700 dark:text-amber-300' : loading || !lastSync ? 'text-slate-500' : 'text-emerald-700 dark:text-emerald-400'}>{summary}</span>
          </div>
          {lastSync && (
            <p className="text-slate-600 dark:text-slate-300">
              {error ? 'Đang hiển thị dữ liệu lúc ' : 'Cập nhật lúc '}{lastSync} · {homes} nhà · {devices} thiết bị · {documents} tài liệu
            </p>
          )}
          {source === 'emulator' && <p className="text-slate-500 dark:text-slate-400">Bản Dev chỉ hiển thị dữ liệu mẫu trên máy này.</p>}
        </div>
      </div>
      <button type="button" disabled={loading} onClick={onCheck}
        className="inline-flex min-h-10 items-center gap-2 rounded-xl bg-indigo-600 px-3 py-2 text-xs font-semibold text-white hover:bg-indigo-700 disabled:opacity-60">
        <RefreshCw aria-hidden className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
        {loading ? 'Đang kiểm tra…' : 'Kiểm tra dữ liệu'}
      </button>
    </section>
  );
}
