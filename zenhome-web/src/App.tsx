import React, { useState, useEffect } from 'react';
import { useFirebaseRealtimeData } from './hooks/useFirebaseRealtimeData';
import { AdminSidebar, AdminTab } from './components/admin/AdminSidebar';
import { DataStatus } from './components/admin/DataStatus';
import { AdminHeader } from './components/admin/AdminHeader';
import { OverviewView } from './components/admin/OverviewView';
import { CustomerList } from './components/admin/CustomerList';
import { CustomerDetailModal } from './components/admin/CustomerDetailModal';
import { DeleteCustomerModal } from './components/admin/DeleteCustomerModal';
import { ErrorLogsView } from './components/admin/ErrorLogsView';
import { BugReportsView } from './components/admin/BugReportsView';
import { DatabaseExplorer } from './components/admin/DatabaseExplorer';
import { HardwareFleetView } from './components/admin/HardwareFleetView';
import { BackupServerView } from './components/admin/BackupServerView';
import { ApiDocsView } from './components/admin/ApiDocsView';
import { AppVersionModal } from './components/admin/AppVersionModal';
import { Esp32OtaModal } from './components/admin/Esp32OtaModal';
import { PasskeyManagerModal } from './components/admin/PasskeyManagerModal';
import { RealCustomerUser } from './types/admin';
import { AdminLoginView } from './components/admin/AdminLoginView';
import { getTabFromPath, getPathForTab, navigateToTab } from './utils/routes';
import { getAdminSecret, DEFAULT_SERVER_URL } from './services/backupServerService';
import { isNamedSession } from './services/adminAccounts';
import { useJournalRead } from './hooks/useJournalRead';
import { readAlertTotals } from './services/operations';
import { useSystemAlerts } from './hooks/useSystemAlerts';
import { Info, X } from 'lucide-react';
import { motion, AnimatePresence } from 'motion/react';

const AdminAccountsView = React.lazy(() => import('./components/admin/AdminAccountsView'));
const TeamConsole = React.lazy(() => import('./components/admin/TeamConsole'));
const AdminActivityView = React.lazy(() => import('./components/admin/AdminActivityView'));

export const App: React.FC = () => {
  // Authentication Guard State (SEC-04: Master Key Gate)
  const [isAuthenticated, setIsAuthenticated] = useState<boolean>(() => {
    return Boolean(getAdminSecret());
  });

  // ZH-HIGH-16 & ZH-MED-19: Thu hồi phiên ở phía máy chủ và đồng bộ đa tab tức thì
  const [notice, setNotice] = useState('');
  const handleLogout = () => {
    const adminKey = getAdminSecret();
    if (adminKey) {
      // Lock the UI immediately, even while the server is unreachable.
      void fetch(`${DEFAULT_SERVER_URL}/api/v1/auth/logout`, {
        method: 'POST',
        keepalive: true,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${adminKey}`,
          'x-api-key': adminKey,
        },
      }).catch(() => {});
    }
    sessionStorage.removeItem('zenhome_admin_key');
    sessionStorage.removeItem('zenhome_auth_method');
    sessionStorage.removeItem('zenhome_passkey_name');
    try {
      localStorage.removeItem('zenhome_admin_key');
      localStorage.removeItem('zenhome_auth_method');
      localStorage.removeItem('zenhome_passkey_name');
      // Kích hoạt storage event cho các tab khác
      if (!isNamedSession(adminKey)) localStorage.setItem('zenhome_logout_event', String(Date.now()));
    } catch (_) {}

    // ZH-MED-19: Bắn tín hiệu qua BroadcastChannel cho các tab cùng origin
    if (!isNamedSession(adminKey) && typeof window !== 'undefined' && 'BroadcastChannel' in window) {
      try {
        const bc = new BroadcastChannel('zenhome_auth_channel');
        bc.postMessage({ type: 'LOGOUT', timestamp: Date.now() });
        bc.close();
      } catch (_) {}
    }

    setIsAuthenticated(false);
  };

  // ZH-MED-19: Lắng nghe sự kiện Đăng xuất liên tab qua BroadcastChannel và Storage Event
  useEffect(() => {
    let bc: BroadcastChannel | null = null;
    if (typeof window !== 'undefined' && 'BroadcastChannel' in window) {
      try {
        bc = new BroadcastChannel('zenhome_auth_channel');
        bc.onmessage = (event) => {
          if (event.data?.type === 'LOGOUT' && !isNamedSession(getAdminSecret())) {
            sessionStorage.removeItem('zenhome_admin_key');
            sessionStorage.removeItem('zenhome_auth_method');
            sessionStorage.removeItem('zenhome_passkey_name');
            setIsAuthenticated(false);
            setNotice('🔒 Phiên quản trị đã kết thúc từ một tab khác.');
          }
        };
      } catch (_) {}
    }

    const onStorage = (e: StorageEvent) => {
      if (isNamedSession(getAdminSecret())) return;
      if (e.key === 'zenhome_logout_event' || (e.key === 'zenhome_admin_key' && !e.newValue)) {
        sessionStorage.removeItem('zenhome_admin_key');
        sessionStorage.removeItem('zenhome_auth_method');
        sessionStorage.removeItem('zenhome_passkey_name');
        setIsAuthenticated(false);
        setNotice('🔒 Phiên quản trị đã kết thúc từ một tab khác.');
      }
    };

    window.addEventListener('storage', onStorage);

    return () => {
      if (bc) bc.close();
      window.removeEventListener('storage', onStorage);
    };
  }, []);

  // Tự động khóa bảng điều khiển sau 15 phút không thao tác (Security Auto-Lock)
  useEffect(() => {
    if (!isAuthenticated) return;
    const INACTIVITY_TIMEOUT = 15 * 60 * 1000;
    let timer: any;
    const resetTimer = () => {
      clearTimeout(timer);
      timer = setTimeout(() => {
        handleLogout();
        setNotice('🔒 Bảng điều khiển đã tự động khóa do không hoạt động trong 15 phút.');
      }, INACTIVITY_TIMEOUT);
    };
    const events = ['mousemove', 'keydown', 'mousedown', 'touchstart', 'scroll'];
    events.forEach(evt => window.addEventListener(evt, resetTimer, { passive: true }));
    resetTimer();
    return () => {
      clearTimeout(timer);
      events.forEach(evt => window.removeEventListener(evt, resetTimer));
    };
  }, [isAuthenticated]);

  const expireSession = React.useCallback(() => {
    sessionStorage.removeItem('zenhome_admin_key');
    sessionStorage.removeItem('zenhome_auth_method');
    sessionStorage.removeItem('zenhome_passkey_name');
    setNotice('Phiên quản trị đã hết hạn hoặc bị thu hồi. Vui lòng đăng nhập lại.');
    setIsAuthenticated(false);
  }, []);

  useEffect(() => {
    const lock = () => {
      handleLogout();
      setNotice('Đã khóa phiên quản trị. Vui lòng đăng nhập lại.');
    };
    window.addEventListener('zenhome:lock', lock);
    return () => window.removeEventListener('zenhome:lock', lock);
  }, []);

  if (!isAuthenticated) {
    return (
      <>
        <AdminLoginView onLoginSuccess={() => {
          setNotice('');
          setIsAuthenticated(true);
        }} />
        {notice && <p role="status" className="fixed bottom-3 inset-x-3 z-20 mx-auto max-w-lg rounded-xl bg-slate-800 px-4 py-3 text-center text-sm text-white shadow-lg">{notice}</p>}
      </>
    );
  }

  if (isNamedSession(getAdminSecret())) {
    return <React.Suspense fallback={<p role="status">Đang kiểm tra phiên quản trị…</p>}>
      <TeamConsole onExpired={expireSession} onLogout={handleLogout} onPasswordChanged={() => {
        expireSession();
        setNotice('Đã đổi mật khẩu và thu hồi tất cả phiên. Vui lòng đăng nhập lại.');
      }} />
    </React.Suspense>;
  }

  return <AdminDashboard handleLogout={handleLogout} expireSession={expireSession} />;
};

// Keep data, subscriptions, open dialogs and pending UI callbacks local to this login.
const AdminDashboard = ({ handleLogout, expireSession }: { handleLogout: () => void; expireSession: () => void }) => {
  // Theme
  const [isDark, setIsDark] = useState<boolean>(() => {
    const saved = localStorage.getItem('zenhome_admin_theme');
    return saved !== null ? saved === 'dark' : true;
  });

  // Active tab
  const [activeTab, setActiveTab] = useState<AdminTab>(() => {
    return getTabFromPath(window.location.pathname, window.location.hash);
  });

  // Đồng bộ hóa URL Browser và Tab hiển thị (HTML5 History API)
  const handleTabSelect = (tab: AdminTab) => {
    setActiveTab(tab);
    navigateToTab(tab);
  };

  useEffect(() => {
    // Chuẩn hóa URL khi vừa mở trang (nếu ở '/' hoặc '/admin' thì đưa về '/admin/overview')
    const canonical = getPathForTab(activeTab);
    if (window.location.pathname !== canonical && !window.location.hash) {
      navigateToTab(activeTab, true);
    }

    // Lắng nghe sự kiện Back / Forward của trình duyệt
    const onPopState = () => {
      const tab = getTabFromPath(window.location.pathname, window.location.hash);
      setActiveTab(tab);
    };

    window.addEventListener('popstate', onPopState);
    return () => window.removeEventListener('popstate', onPopState);
  }, [activeTab]);

  const [searchQuery, setSearchQuery] = useState('');

  // Selected customer for modal
  const [selectedCustomer, setSelectedCustomer] = useState<RealCustomerUser | null>(null);

  // Customer selected for GDPR Deletion
  const [customerToDelete, setCustomerToDelete] = useState<RealCustomerUser | null>(null);

  // Toast banner
  const [toastMessage, setToastMessage] = useState<string | null>(null);

  // App Version OTA Modal
  const [showVersionModal, setShowVersionModal] = useState<boolean>(false);

  // ESP32 Firmware OTA Modal
  const [showEsp32OtaModal, setShowEsp32OtaModal] = useState<boolean>(false);

  // Passkey FIDO2 Management Modal
  const [showPasskeyModal, setShowPasskeyModal] = useState<boolean>(false);

  const toastTimer = React.useRef<number | undefined>(undefined);
  useEffect(() => () => window.clearTimeout(toastTimer.current), []);
  const showToast = (msg: string) => {
    setToastMessage(msg);
    window.clearTimeout(toastTimer.current);
    toastTimer.current = window.setTimeout(() => setToastMessage(null), 3200);
  };

  // Real-time Firebase data hook with Continuous Updates
  const {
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
    triggerManualSync,
    updateReportStatus,
    deleteReport,
    toggleCrashResolved,
    deleteCrashLog,
    sendTestCrash,
    batchResolve,
  } = useFirebaseRealtimeData(activeTab !== 'activity' && activeTab !== 'admins', expireSession);

  // Sync theme
  useEffect(() => {
    if (isDark) {
      document.documentElement.classList.add('dark');
      localStorage.setItem('zenhome_admin_theme', 'dark');
    } else {
      document.documentElement.classList.remove('dark');
      localStorage.setItem('zenhome_admin_theme', 'light');
    }
  }, [isDark]);

  // Keep selectedCustomer in sync with real-time updates
  useEffect(() => {
    if (selectedCustomer) {
      const updated = customers.find(c => c.id === selectedCustomer.id);
      if (updated) {
        setSelectedCustomer(updated);
      } else {
        setSelectedCustomer(null);
      }
    }
  }, [customers]);

  const handleDeleteRequest = (customerId: string, transactionId: string) => {
    setCustomerToDelete(null);
    if (selectedCustomer?.id === customerId) setSelectedCustomer(null);
    // Acceptance only queues work. Leave all rows visible until the server confirms removal.
    showToast(`Máy chủ đã nhận yêu cầu xóa ${customerId} (mã ${transactionId}). Đang chờ xử lý.`);
    void triggerManualSync();
  };

  const dailyAlerts = useJournalRead('alert-total', readAlertTotals, expireSession, 0, true);

  // P3: Real-Time Hardware Anomaly Ingestion & WebSocket Alert Stream
  const {
    alerts,
    activeAnomaliesCount,
    isSocketConnected,
    dismissAlert,
    clearAllAlerts,
  } = useSystemAlerts(true, activeTab !== 'activity' && activeTab !== 'admins' && source === 'cloud');

  return (
    <div className="flex h-screen overflow-hidden bg-slate-50 dark:bg-slate-950 text-slate-900 dark:text-slate-100 antialiased font-sans transition-colors">
      
      {/* Sidebar Navigation */}
      <AdminSidebar
        alertCount={dailyAlerts.error ? undefined : dailyAlerts.data?.total}
        activeTab={activeTab}
        source={source}
        hasDashboardData={syncCount > 0}
        onSelectTab={handleTabSelect}
        totalCustomers={customers.length}
        totalCrashes={crashLogs.length}
        totalReports={bugReports.length}
        totalDocs={databaseDocs.length}
        anomaliesCount={activeAnomaliesCount}
        onLogout={handleLogout}
      />

      {/* Main Content Area */}
      <div className="flex-1 flex flex-col min-w-0 overflow-hidden">
        
        {/* Top Header with Continuous Stream Ticker */}
        <AdminHeader
          searchQuery={searchQuery}
          onSearchChange={(q) => {
            setSearchQuery(q);
            if (q && activeTab !== 'customers') handleTabSelect('customers');
          }}
          isDark={isDark}
          onToggleTheme={() => setIsDark(!isDark)}
          lastSyncTime={lastSyncTime}
          secondsAgo={secondsAgo}
          pingMs={pingMs}
          syncCount={syncCount}
          isLiveStreaming={isLiveStreaming}
          onToggleLiveStreaming={() => setIsLiveStreaming(!isLiveStreaming)}
          onTriggerManualSync={triggerManualSync}
          autoRefreshInterval={autoRefreshInterval}
          onSelectInterval={setAutoRefreshInterval}
          onNavigateToBackupServer={() => handleTabSelect('backup_server')}
          isSyncing={isLoading}
          customers={customers}
          onSelectCustomer={setSelectedCustomer}
          activeTab={activeTab}
          onLogout={handleLogout}
          onOpenPasskeyManager={() => setShowPasskeyModal(true)}
        />

        {/* Scrollable Main Views with Animate UI Fluid Transitions */}
        <main className="flex-1 overflow-y-auto p-4 sm:p-6 scrollbar-thin">
          {activeTab !== 'activity' && activeTab !== 'admins' && (activeTab === 'overview' || activeTab === 'database' || error || readWarning) && (
            <DataStatus
              source={source} loading={isLoading} error={error} warning={readWarning}
              lastSync={lastSyncTime} homes={customers.length} devices={stats.totalDevices}
              documents={databaseDocs.length} onCheck={triggerManualSync}
            />
          )}
          <AnimatePresence mode="wait">
            <motion.div 
              key={activeTab} 
              initial={{ opacity: 0, y: 10 }}
              animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, y: -10 }}
              transition={{ duration: 0.22, ease: [0.22, 1, 0.36, 1] }}
              className="max-w-7xl mx-auto"
            >
            
            {activeTab === 'overview' && syncCount > 0 && (
              <OverviewView
                stats={stats}
                customers={customers}
                crashes={crashLogs}
                onSelectCustomer={(c) => setSelectedCustomer(c)}
                onNavigateToCustomers={() => handleTabSelect('customers')}
                onNavigateToCrashes={() => handleTabSelect('crash_logs')}
                onOpenVersionModal={() => setShowVersionModal(true)}
                onOpenEsp32Modal={() => setShowEsp32OtaModal(true)}
                onNavigateToBackupServer={() => handleTabSelect('backup_server')}
                alerts={alerts}
                onDismissAlert={dismissAlert}
                onClearAllAlerts={clearAllAlerts}
                isSocketConnected={isSocketConnected}
                onNavigateToFleet={() => handleTabSelect('fleet')}
              />
            )}

            {activeTab === 'customers' && (
              <CustomerList
                customers={customers}
                onSelectCustomer={(c) => setSelectedCustomer(c)}
                onDeleteCustomer={(c) => setCustomerToDelete(c)}
                searchQuery={searchQuery}
                isLoading={isLoading && syncCount === 0}
              />
            )}

            {activeTab === 'bug_reports' && (
              <BugReportsView
                reports={bugReports}
                onUpdateStatus={updateReportStatus}
                onDeleteReport={deleteReport}
              />
            )}

            {activeTab === 'crash_logs' && (
              <ErrorLogsView
                crashLogs={crashLogs}
                onSelectCustomerById={(userId) => {
                  const found = customers.find(c => c.id === userId);
                  if (found) setSelectedCustomer(found);
                }}
                onToggleResolved={toggleCrashResolved}
                onDeleteCrash={deleteCrashLog}
                onSendTestCrash={sendTestCrash}
                onBatchResolve={batchResolve}
                onShowToast={showToast}
              />
            )}

            {activeTab === 'database' && syncCount > 0 && (
              <DatabaseExplorer
                documents={databaseDocs}
              />
            )}

            {activeTab === 'fleet' && (
              <HardwareFleetView
                customers={customers}
                onSelectCustomer={(c) => setSelectedCustomer(c)}
                alerts={alerts}
                onDismissAlert={dismissAlert}
              />
            )}

            {activeTab === 'backup_server' && (
              <BackupServerView customers={customers} onRestored={() => void triggerManualSync()} onExpired={expireSession} />
            )}

            {activeTab === 'activity' && (
              <React.Suspense fallback={<p role="status">Đang mở nhật ký…</p>}>
                <AdminActivityView onExpired={expireSession} />
              </React.Suspense>
            )}

            {activeTab === 'admins' && (
              <React.Suspense fallback={<p role="status">Đang mở quản lý admin…</p>}>
                <AdminAccountsView onExpired={expireSession} />
              </React.Suspense>
            )}

            {activeTab === 'api_system' && (
              <ApiDocsView />
            )}

            </motion.div>
          </AnimatePresence>
        </main>

      </div>

      {/* Real Customer Detail Drawer Modal */}
      {selectedCustomer && (
        <CustomerDetailModal
          key={selectedCustomer.id}
          customer={selectedCustomer}
          onClose={() => setSelectedCustomer(null)}
          onRequestDelete={(c) => {
            setSelectedCustomer(null);
            setCustomerToDelete(c);
          }}
        />
      )}

      {customerToDelete && (
        <DeleteCustomerModal
          key={customerToDelete.id}
          customer={customerToDelete}
          onClose={() => setCustomerToDelete(null)}
          onRequestAccepted={handleDeleteRequest}
        />
      )}

      {/* App Version OTA Publisher Modal */}
      <AppVersionModal
        isOpen={showVersionModal}
        onClose={() => setShowVersionModal(false)}
        onSuccessNotification={(msg) => {
          showToast(msg);
          void triggerManualSync();
        }}
      />

      {/* ESP32 Firmware OTA Publisher Modal */}
      <Esp32OtaModal
        isOpen={showEsp32OtaModal}
        onClose={() => setShowEsp32OtaModal(false)}
        customers={customers}
        onSuccessNotification={(msg) => showToast(msg)}
      />

      {/* Passkey FIDO2 Management Modal */}
      <PasskeyManagerModal
        isOpen={showPasskeyModal}
        onClose={() => setShowPasskeyModal(false)}
        onShowToast={(msg) => showToast(msg)}
      />

      {/* Toast Notification with Animate UI Spring Motion */}
      <AnimatePresence>
        {toastMessage && (
          <motion.div 
            initial={{ opacity: 0, y: 20, scale: 0.95 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: 20, scale: 0.95 }}
            transition={{ type: "spring", stiffness: 450, damping: 30 }}
            className="fixed bottom-6 right-6 z-50 flex items-center gap-2.5 px-4 py-2.5 rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 shadow-2xl text-xs sm:text-sm font-semibold max-w-md"
          >
            <Info className="w-4 h-4 text-indigo-500 shrink-0" />
            <span role="status" className="flex-1">{toastMessage}</span>
            <button onClick={() => setToastMessage(null)} className="ml-1 text-slate-400 hover:text-slate-900 dark:hover:text-white transition-colors">
              <X className="w-3.5 h-3.5" />
            </button>
          </motion.div>
        )}
      </AnimatePresence>

    </div>
  );
};

export default App;
