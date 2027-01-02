import { waitingForConfirmation } from '../services/adminFetch';
import { useEffect, useRef, useState } from 'react';
import { ActivityReadError } from '../services/adminActivity';
import { getAdminSecret } from '../services/backupServerService';

// Each feed owns one request at a time. Hide old data as soon as the filter or session changes.
export function useJournalRead<T>(key: string, read: (token: string, signal: AbortSignal) => Promise<T>,
    onExpired: () => void, refresh: number, live: boolean) {
  const [state, setState] = useState<{ key: string; data?: T; error?: string; loading: boolean }>({ key, loading: true });
  const reader = useRef(read);
  reader.current = read;
  useEffect(() => {
    let active = true;
    let pending = false;
    let controller: AbortController | undefined;
    let timeout: number | undefined;
    let timer: number | undefined;
    const token = getAdminSecret();
    if (!token) { onExpired(); return; }
    const current = () => active && token === getAdminSecret();
    async function load() {
      if (!current() || pending) return;
      window.clearTimeout(timer);
      pending = true;
      controller = new AbortController();
      const signal = controller.signal;
      timeout = window.setTimeout(() => { if (!waitingForConfirmation()) controller?.abort(); }, 12_000);
      setState(old => ({ key, loading: true, data: old.key === key ? old.data : undefined }));
      try {
        const data = await reader.current(token, signal);
        if (current() && !signal.aborted) setState({ key, data, loading: false });
      } catch (err) {
        if (!current()) return;
        const status = err instanceof ActivityReadError ? err.status : undefined;
        if (status === 401) { onExpired(); return; }
        const error = signal.aborted ? 'Máy chủ chưa phản hồi sau 12 giây.' :
          err instanceof ActivityReadError ? err.message : 'Mất kết nối với máy chủ.';
        setState(old => ({ key, loading: false, error, data: status !== 403 && key === old.key ? old.data : undefined }));
      } finally {
        window.clearTimeout(timeout);
        pending = false;
        if (current() && live && !document.hidden) timer = window.setTimeout(load, 15_000);
      }
    }
    const visibility = () => {
      if (document.hidden) window.clearTimeout(timer);
      else if (live) void load();
    };
    void load();
    document.addEventListener('visibilitychange', visibility);
    return () => {
      active = false;
      controller?.abort();
      window.clearTimeout(timer);
      window.clearTimeout(timeout);
      document.removeEventListener('visibilitychange', visibility);
    };
  }, [key, refresh, onExpired, live]);
  return state.key === key ? state : { key, loading: true, data: undefined, error: undefined };
}
