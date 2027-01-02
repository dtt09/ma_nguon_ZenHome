import { useEffect, useRef, useState } from 'react';
import { AlertTriangle, CheckCircle2, Database, LoaderCircle } from 'lucide-react';
import { getAdminSecret } from '../../services/backupServerService';
import { previewBackup, restoreBackup, RestoreError, type BackupPreview } from '../../services/backupRestore';

type State =
  | { step: 'checking' }
  | { step: 'ready'; preview: BackupPreview }
  | { step: 'writing' }
  | { step: 'done'; restored: number; skipped: number }
  | { step: 'failed'; message: string };

const number = new Intl.NumberFormat('vi-VN');
const time = new Intl.DateTimeFormat('vi-VN', {
  timeZone: 'Asia/Ho_Chi_Minh', day: '2-digit', month: '2-digit', year: 'numeric',
  hour: '2-digit', minute: '2-digit', second: '2-digit',
});
const names = { profiles: 'Hồ sơ', related: 'Tài liệu thuộc hồ sơ', schedules: 'Lịch trên máy chủ', timers: 'Hẹn giờ trên máy chủ' };

interface Props {
  backupId: string;
  onClose: () => void;
  onRestored: () => void;
  onExpired: () => void;
}

export function BackupRestoreDialog({ backupId, onClose, onRestored, onExpired }: Props) {
  const dialog = useRef<HTMLDialogElement>(null);
  const [state, setState] = useState<State>({ step: 'checking' });
  const [attempt, setAttempt] = useState(0);
  const writing = useRef(false);

  useEffect(() => {
    const element = dialog.current!;
    element.showModal();
    return () => element.close();
  }, []);

  useEffect(() => {
    const token = getAdminSecret();
    if (!token) { onExpired(); return; }
    let active = true;
    const controller = new AbortController();
    const timeout = window.setTimeout(() => controller.abort(), 15_000);
    void previewBackup(backupId, token, controller.signal).then(preview => {
      if (active && getAdminSecret() === token) setState({ step: 'ready', preview });
    }).catch(error => {
      if (!active || getAdminSecret() !== token) return;
      if (error instanceof RestoreError && error.status === 401) { onExpired(); return; }
      setState({ step: 'failed', message: error instanceof RestoreError ? error.message
        : 'Chưa nhận được thông tin tệp. Hãy kiểm tra kết nối rồi thử lại.' });
    }).finally(() => window.clearTimeout(timeout));
    return () => { active = false; window.clearTimeout(timeout); controller.abort(); };
  }, [backupId, attempt, onExpired]);

  async function confirm() {
    if (state.step !== 'ready' || !state.preview.totalDocuments || writing.current) return;
    const token = getAdminSecret();
    if (!token) { onExpired(); return; }
    writing.current = true;
    setState({ step: 'writing' });
    try {
      const result = await restoreBackup(backupId, token, state.preview);
      if (!dialog.current || getAdminSecret() !== token) return;
      setState({ step: 'done', ...result });
      onRestored();
    } catch (error) {
      if (!dialog.current || getAdminSecret() !== token) return;
      if (error instanceof RestoreError && error.status === 401) { onExpired(); return; }
      setState({ step: 'failed', message: error instanceof RestoreError ? error.message : 'Hãy kiểm tra dữ liệu trước khi thử lại.' });
    } finally {
      writing.current = false;
    }
  }

  const busy = state.step === 'writing';
  return (
    <dialog ref={dialog} aria-labelledby="restore-heading" aria-describedby="restore-file"
      onCancel={event => { event.preventDefault(); if (!busy) onClose(); }}
      className="m-auto w-[min(32rem,calc(100vw-2rem))] max-h-[90dvh] rounded-2xl bg-white p-5 text-sm text-slate-900 shadow-2xl backdrop:bg-slate-950/60 dark:bg-slate-900 dark:text-slate-100 sm:p-6">
      <div className="flex items-center gap-3">
        <Database className="size-5 shrink-0 text-indigo-600 dark:text-indigo-400" aria-hidden />
        <h2 id="restore-heading" className="text-lg font-bold">{state.step === 'done' ? 'Kết quả khôi phục' : 'Kiểm tra bản sao lưu'}</h2>
      </div>
      <p id="restore-file" className="mb-5 mt-2 break-all font-mono text-xs text-slate-600 dark:text-slate-400">{backupId}</p>
      {(busy || state.step === 'checking') && (
        <p role="status" className="flex items-center gap-2 py-4">
          <LoaderCircle className="size-4 animate-spin" aria-hidden />
          {busy ? 'Đang khôi phục dữ liệu. Vui lòng đợi máy chủ xác nhận.' : 'Đang kiểm tra tệp trên máy chủ…'}
        </p>
      )}
      {state.step === 'ready' && (
        <>
          <p className="mb-3 text-slate-600 dark:text-slate-300">
            {time.format(Date.parse(state.preview.createdAt))} (giờ Việt Nam) · {number.format(state.preview.sizeBytes)} byte
          </p>
          <dl className="rounded-xl bg-slate-50 px-4 py-2 dark:bg-slate-800">
            {(Object.keys(names) as (keyof typeof names)[]).map(key => (
              <div key={key} className="flex justify-between gap-3 py-1.5">
                <dt>{names[key]}</dt>
                <dd className="font-medium tabular-nums">{number.format(state.preview.counts[key])}</dd>
              </div>
            ))}
            <div className="mt-1 flex justify-between gap-3 border-t border-slate-200 pb-1 pt-3 font-bold dark:border-slate-700">
              <dt>Tổng tài liệu trong tệp</dt><dd>{number.format(state.preview.totalDocuments)}</dd>
            </div>
          </dl>
          <div className="mt-4 flex gap-2 text-sm leading-5 text-amber-800 dark:text-amber-300">
            <AlertTriangle className="mt-0.5 size-4 shrink-0" aria-hidden />
            <p>{!state.preview.totalDocuments ? 'Tệp trống. Hãy chọn bản sao lưu khác.' :
              'Khôi phục có thể ghi đè dữ liệu hiện tại trong Firestore. Máy chủ sẽ bỏ qua hồ sơ không khớp chủ sở hữu và lịch không khớp thiết bị.'}
              {state.preview.missingUid > 0 && ` Có ${number.format(state.preview.missingUid)} hồ sơ thiếu UID.`}
            </p>
          </div>
        </>
      )}
      {state.step === 'failed' && <p role="alert" className="text-rose-700 dark:text-rose-300">{state.message}</p>}
      {state.step === 'done' && (
        <p role="status" className="flex items-start gap-2">
          <CheckCircle2 className="size-5 shrink-0 text-emerald-600" aria-hidden />
          Đã khôi phục {number.format(state.restored)} tài liệu. Đã bỏ qua {number.format(state.skipped)} tài liệu.
        </p>
      )}
      <div className="mt-6 flex flex-wrap justify-end gap-2">
        <button autoFocus onClick={onClose} disabled={busy}
          className="rounded-xl border border-slate-300 px-4 py-2 font-semibold disabled:opacity-50 dark:border-slate-600">
          {state.step === 'ready' || state.step === 'checking' ? 'Hủy' : 'Đóng'}
        </button>
        {state.step === 'failed' && (
          <button onClick={() => { setState({ step: 'checking' }); setAttempt(n => n + 1); }}
            className="rounded-xl bg-indigo-600 px-4 py-2 font-semibold text-white">Kiểm tra lại</button>
        )}
        {state.step === 'ready' && state.preview.totalDocuments > 0 && (
          <button onClick={confirm} className="rounded-xl bg-rose-700 px-4 py-2 font-semibold text-white hover:bg-rose-800">
            Xác nhận khôi phục
          </button>
        )}
      </div>
    </dialog>
  );
}
