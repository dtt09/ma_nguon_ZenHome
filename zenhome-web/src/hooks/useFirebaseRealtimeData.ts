import { useState, useEffect, useRef, useCallback } from 'react';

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

export function useFirebaseRealtimeData(enabled: boolean = true) {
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

  // Core full-sync function: Reads all users, sessions, crash logs, and bug reports
  const performFullSync = useCallback(async (isForced = false) => {
    // 0. Khử xung đột: Nếu tính năng chưa bật hoặc chưa đăng nhập, hủy ngay tránh lỗi 401
    const adminKey = getAdminSecret();
    if (!enabled || !adminKey || !isMountedRef.current) {
      if (isMountedRef.current) setIsLoading(false);
      return;
    }

    // A polling tick must not keep cancelling slow reads. Manual refresh supersedes them.
    if (!isForced && abortControllerRef.current) return;
    abortControllerRef.current?.abort();
    setIsLoading(true);

    const controller = new AbortController();
    abortControllerRef.current = controller;

    const startTime = Date.now();

    // 1. ƯU TIÊN SỐ 1: Đồng bộ qua Backend Unified API (với x-api-key Admin và Bearer Token)
    // Server sử dụng Firebase Admin SDK (độc quyền service account) nên vượt qua hoàn toàn các hạn chế phân quyền client-side
    const headers: Record<string, string> = {
      'Content-Type': 'application/json',
      'x-api-key': adminKey,
      'Authorization': `Bearer ${adminKey}`,
    };

    const url = isForced ? '/api/v1/system/dashboard-sync?force=true' : '/api/v1/system/dashboard-sync';

    try {
      const res = await fetch(url, { headers, signal: controller.signal });
      if (res.ok) {
        const json = await res.json();
        if (json.success) {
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

          if (!isMountedRef.current || controller.signal.aborted) return;
          setCustomers(sanitizedCustomers);
          setCrashLogs(sanitizedCrashLogs);
          setBugReports(sanitizedBugReports);
          setDatabaseDocs(sanitizedDatabaseDocs);
          if (json.stats) setStats(json.stats);

          setPingMs(Date.now() - startTime);
          setSecondsAgo(0);
          setLastSyncTime(new Date().toLocaleTimeString('vi-VN'));
          setSyncCount(prev => prev + 1);
          setError(null);
          return;
        }
      }
      throw new Error('Máy chủ từ chối yêu cầu đồng bộ (' + res.status + ').');
    } catch (err: any) {
      if (controller.signal.aborted || !isMountedRef.current) return;
      setError(err.message || 'Không thể kết nối đến máy chủ quản trị.');
    } finally {
      if (abortControllerRef.current === controller) {
        abortControllerRef.current = null;
        if (isMountedRef.current) setIsLoading(false);
      }
    }
  }, [enabled]);

  // 1. Initial immediate sync on mount (Chỉ chạy khi đã xác thực admin)
  useEffect(() => {
    if (enabled && getAdminSecret()) {
      performFullSync(false);
    } else {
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
