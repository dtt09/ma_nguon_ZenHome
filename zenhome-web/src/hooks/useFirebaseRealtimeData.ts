import { waitingForConfirmation } from '../services/adminFetch';
import { useState, useEffect, useRef, useCallback } from 'react';

import { DashboardReadError, describeIssues, detectDataSource, readDashboard, type DataSource } from '../services/dashboardRead';
import { formatFirestoreTimestamp } from '../services/firebaseService';
import { writeDashboard } from '../services/dashboardActions';
import { getAdminSecret } from '../services/backupServerService';
import { 
  RealCustomerUser, 
  RealCrashLog, 
  RealDatabaseDoc, 
  RealSystemStats, 
  RealBugReport 
} from '../types/admin';

export function useFirebaseRealtimeData(enabled = true, onExpired?: () => void) {
  const [customers, setCustomers] = useState<RealCustomerUser[]>([]);
  const [crashLogs, setCrashLogs] = useState<RealCrashLog[]>([]);
  const [bugReports, setBugReports] = useState<RealBugReport[]>([]);
  const [databaseDocs, setDatabaseDocs] = useState<RealDatabaseDoc[]>([]);
  const [stats, setStats] = useState<RealSystemStats>({
    totalCustomers: 0,
    totalSessions: 0,
    totalDevices: 0,
    totalCrashes: 0,
    totalReports: 0,
    onlineEspCount: 0,
  });
  const [isLoading, setIsLoading] = useState(true);
  const [source, setSource] = useState<DataSource>('unknown');
  const [readWarning, setReadWarning] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [lastSyncTime, setLastSyncTime] = useState<string>('');
  const [secondsAgo, setSecondsAgo] = useState<number>(0);
  const [pingMs, setPingMs] = useState<number>(0);
  const [syncCount, setSyncCount] = useState<number>(0);
  const [isLiveStreaming, setIsLiveStreaming] = useState<boolean>(true);
  const [autoRefreshInterval, setAutoRefreshInterval] = useState<number>(30); // 30s safe heartbeat interval

  const abortControllerRef = useRef<AbortController | null>(null);
  const isMountedRef = useRef<boolean>(true);

  useEffect(() => {
    isMountedRef.current = true;
    return () => {
      isMountedRef.current = false;
      if (abortControllerRef.current) {
        abortControllerRef.current.abort();
        abortControllerRef.current = null;
      }
    };
  }, []);

  const performFullSync = useCallback(async (isForced = false) => {
    if (!enabled || !isMountedRef.current) return;
    const adminKey = getAdminSecret();
    if (!adminKey) {
      setIsLoading(false);
      onExpired?.();
      return;
    }
    if (!isForced && abortControllerRef.current) return;
    abortControllerRef.current?.abort();
    const controller = new AbortController();
    abortControllerRef.current = controller;
    const current = () => isMountedRef.current && abortControllerRef.current === controller && getAdminSecret() === adminKey;
    const startTime = performance.now();
    const timer = window.setTimeout(() => { if (!waitingForConfirmation()) controller.abort(); }, 25000);
    setIsLoading(true);

    try {
      const json = await readDashboard(adminKey, isForced, controller.signal);
      if (!current() || controller.signal.aborted) return;
      const sanitizedCustomers = (json.customers || []).map((c: any) => ({
        ...c,
        createdAt: formatFirestoreTimestamp(c.createdAt),
        sessions: (c.sessions || []).map((s: any) => ({
          ...s,
          lastLogin: formatFirestoreTimestamp(s.lastLogin),
          firstSeen: formatFirestoreTimestamp(s.firstSeen),
          lastAccess: formatFirestoreTimestamp(s.lastAccess),
        })),
        crashLogs: (c.crashLogs || []).map((cr: any) => ({
          ...cr,
          timestamp: formatFirestoreTimestamp(cr.timestamp),
        })),
      }));

      const sanitizedCrashLogs = (json.crashLogs || []).map((cr: any) => ({
        ...cr,
        timestamp: formatFirestoreTimestamp(cr.timestamp),
      }));

      const sanitizedBugReports = (json.bugReports || []).map((b: any) => ({
        ...b,
        createdAt: formatFirestoreTimestamp(b.createdAt),
      }));

      const sanitizedDatabaseDocs = (json.databaseDocs || []).map((d: any) => ({
        ...d,
        updatedAt: formatFirestoreTimestamp(d.updatedAt),
      }));

      setCustomers(sanitizedCustomers);
      setCrashLogs(sanitizedCrashLogs);
      setBugReports(sanitizedBugReports);
      setDatabaseDocs(sanitizedDatabaseDocs);
      setStats(json.stats);
      if (json.source === 'emulator' || json.source === 'cloud') setSource(json.source);
      setReadWarning(describeIssues(json.readIssues));
      setPingMs(Math.round(performance.now() - startTime));
      setSecondsAgo(0);
      setLastSyncTime(new Date().toLocaleTimeString('vi-VN'));
      setSyncCount(prev => prev + 1);
      setError(null);
    } catch (err) {
      if (!current()) return;
      if (err instanceof DashboardReadError && err.status === 401 && onExpired) {
        onExpired();
        return;
      }
      setError(controller.signal.aborted ? 'Đã chờ 25 giây. Hãy kiểm tra kết nối rồi thử lại.'
        : err instanceof DashboardReadError ? err.message
        : 'Không tải được dữ liệu. Hãy kiểm tra kết nối đến máy chủ rồi thử lại.');
    } finally {
      window.clearTimeout(timer);
      if (abortControllerRef.current === controller) {
        abortControllerRef.current = null;
        if (isMountedRef.current) setIsLoading(false);
      }
    }
  }, [enabled, onExpired]);

  const hasData = syncCount > 0;
  useEffect(() => {
    if (!enabled || !hasData || source !== 'unknown') return;
    const controller = new AbortController();
    const timer = window.setTimeout(() => controller.abort(), 3500);
    void detectDataSource(getAdminSecret(), controller.signal).then(value => {
      if (!controller.signal.aborted) setSource(value);
    });
    return () => {
      window.clearTimeout(timer);
      controller.abort();
    };
  }, [enabled, hasData, source]);

  // 1. Initial immediate sync on mount (Chỉ chạy khi đã xác thực admin)
  useEffect(() => {
    if (enabled) {
      void performFullSync(false);
    } else {
      abortControllerRef.current?.abort();
      abortControllerRef.current = null;
      setReadWarning('');
      setIsLoading(false);
    }
  }, [enabled, performFullSync]);

  // 3. Tab Visibility Awareness: Tạm dừng polling khi tab bị ẩn, kích hoạt lại ngay khi quay lại tab
  useEffect(() => {
    const handleVisibilityChange = () => {
      if (!document.hidden && isLiveStreaming && enabled && getAdminSecret()) {
        performFullSync(true);
      }
    };
    document.addEventListener('visibilitychange', handleVisibilityChange);
    return () => document.removeEventListener('visibilitychange', handleVisibilityChange);
  }, [enabled, isLiveStreaming, performFullSync]);

  // 4. Continuous Active Polling Interval (Chỉ chạy khi tab đang active & đã xác thực admin)
  useEffect(() => {
    if (!enabled || !isLiveStreaming || !getAdminSecret()) return;

    const intervalTimer = setInterval(() => {
      if (!document.hidden) {
        performFullSync(false);
      }
    }, Math.max(2000, autoRefreshInterval * 1000));

    return () => clearInterval(intervalTimer);
  }, [enabled, isLiveStreaming, autoRefreshInterval, performFullSync]);

  // 4. Seconds counter tick
  useEffect(() => {
    const ticker = setInterval(() => {
      setSecondsAgo(prev => prev + 1);
    }, 1000);
    return () => clearInterval(ticker);
  }, []);

  const mutate = (path: string, method: 'PATCH' | 'POST' | 'DELETE', body?: object) =>
    writeDashboard(getAdminSecret(), () => performFullSync(true), path, method, body);

  const updateReportStatus = async (id: string, status: RealBugReport['status']) => {
    await mutate('bug-reports/' + encodeURIComponent(id), 'PATCH', { status });
  };
  const deleteReport = async (id: string) => {
    await mutate('bug-reports/' + encodeURIComponent(id), 'DELETE');
  };
  const toggleCrashResolved = async (id: string, current: boolean, path?: string) => {
    await mutate('crash-logs/' + encodeURIComponent(id) + '/resolve', 'PATCH', { isResolved: !current, path });
  };
  const deleteCrashLog = async (id: string, path?: string) => {
    await mutate('crash-logs/' + encodeURIComponent(id), 'DELETE', { path });
  };
  const sendTestCrash = async () => { await mutate('crash-logs/test', 'POST'); };
  const batchResolve = async (filterType: 'socket' | 'all') => {
    const data = await mutate('batch-resolve-crashes', 'POST', { action: 'resolve', filterType });
    return data.message || 'Đã cập nhật trạng thái sự cố.';
  };

  return {
    customers,
    crashLogs,
    bugReports,
    databaseDocs,
    stats,
    isLoading,
    source,
    readWarning,
    error,
    lastSyncTime,
    secondsAgo,
    pingMs,
    syncCount,
    isLiveStreaming,
    setIsLiveStreaming,
    autoRefreshInterval,
    setAutoRefreshInterval,
    triggerManualSync: () => performFullSync(true),
    updateReportStatus,
    deleteReport,
    toggleCrashResolved,
    deleteCrashLog,
    sendTestCrash,
    batchResolve,
  };
}
