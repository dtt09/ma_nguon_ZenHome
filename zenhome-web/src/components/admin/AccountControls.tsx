import { useEffect, useId, useRef, type ReactNode } from 'react';
import { AlertCircle, LoaderCircle, X } from 'lucide-react';

export const panel = 'min-w-0 rounded-2xl border border-slate-200 bg-white dark:border-slate-800 dark:bg-slate-900';
export const muted = 'text-slate-500 dark:text-slate-400';
export const input = 'min-h-10 min-w-0 w-full rounded-xl border border-slate-300 bg-white px-3 py-2 text-sm font-normal text-slate-900 outline-none placeholder:text-slate-500 focus:border-indigo-500 focus:ring-2 focus:ring-indigo-500/20 dark:border-slate-700 dark:bg-slate-950 dark:text-slate-100';
const button = 'inline-flex min-h-10 min-w-0 items-center justify-center gap-2 rounded-xl px-3.5 py-2 text-sm font-semibold transition focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-500 disabled:cursor-not-allowed disabled:opacity-50';
export const primary = button + ' bg-indigo-600 text-white hover:bg-indigo-700 dark:bg-indigo-500 dark:hover:bg-indigo-600';
export const danger = button + ' bg-rose-600 text-white hover:bg-rose-700';
export const secondary = button + ' border border-slate-200 bg-white hover:bg-slate-100 dark:border-slate-700 dark:bg-slate-900 dark:hover:bg-slate-800';
const dateTime = new Intl.DateTimeFormat('vi-VN', {
  timeZone: 'Asia/Ho_Chi_Minh', day: '2-digit', month: '2-digit', year: 'numeric', hour: '2-digit', minute: '2-digit', second: '2-digit', hour12: false,
});
export function when(value?: number | null) {
  return value && Number.isFinite(value) ? dateTime.format(value) : 'Chưa đăng nhập';
}
export function Feedback({ error, retry }: { error?: string; retry?: () => void }) {
  if (!error) return null;
  return <div role="alert" className="flex flex-wrap items-center gap-2 rounded-xl bg-rose-50 p-3 text-sm text-rose-800 dark:bg-rose-950/50 dark:text-rose-200">
    <AlertCircle className="size-4 shrink-0" aria-hidden /><span className="min-w-32 flex-1">{error}</span>
    {retry && <button type="button" className="font-semibold underline" onClick={retry}>Thử lại</button>}
  </div>;
}

export function Loading() {
  return <p role="status" className={'flex items-center gap-2 p-6 text-sm ' + muted}>
    <LoaderCircle className="size-4 animate-spin" aria-hidden /> Đang tải dữ liệu…
  </p>;
}

export function Dialog({ title, children, busy, close, wide }: {
  title: string; children: ReactNode; busy: boolean; close: () => void; wide?: boolean;
}) {
  const ref = useRef<HTMLDialogElement>(null);
  const heading = useId();
  useEffect(() => {
    const modal = ref.current!;
    modal.showModal();
    return () => modal.close();
  }, []);
  return <dialog ref={ref} aria-labelledby={heading} onCancel={event => { event.preventDefault(); if (!busy) close(); }}
    className={'fixed inset-0 m-auto max-h-[92dvh] w-[calc(100%-2rem)] overflow-y-auto rounded-2xl bg-white text-slate-900 shadow-2xl backdrop:bg-slate-950/65 backdrop:backdrop-blur-sm dark:bg-slate-900 dark:text-slate-100 ' +
      (wide ? 'max-w-2xl' : 'max-w-lg')}>
    <div className="flex items-center justify-between gap-3 border-b border-slate-200 px-5 py-4 dark:border-slate-800">
      <h2 id={heading} className="min-w-0 break-words text-lg font-bold">{title}</h2>
      <button type="button" onClick={close} disabled={busy} aria-label="Đóng hộp thoại"
        className="grid size-9 shrink-0 place-items-center rounded-lg hover:bg-slate-100 dark:hover:bg-slate-800">
        <X aria-hidden className="size-5" />
      </button>
    </div>
    <div className="space-y-4 p-5 text-sm leading-6">{children}</div>
  </dialog>;
}
