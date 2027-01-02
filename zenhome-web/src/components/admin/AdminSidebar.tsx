import React from 'react';
import { 
  Users, 
  AlertOctagon, 
  Database, 
  Cpu, 
  BarChart3, 
  Server,
  History,
  UserCog,
  Code2,
  MessageSquareWarning,
  LogOut,
  ChevronLeft,
  ChevronRight
} from 'lucide-react';
import { motion, AnimatePresence } from 'motion/react';
import { getPathForTab } from '../../utils/routes';
import type { DataSource } from '../../services/dashboardRead';

export type AdminTab = 'overview' | 'customers' | 'bug_reports' | 'crash_logs' | 'database' | 'fleet' | 'backup_server' | 'activity' | 'admins' | 'api_system';

interface AdminSidebarProps {
  activeTab: AdminTab;
  source: DataSource;
  hasDashboardData: boolean;
  onSelectTab: (tab: AdminTab) => void;
  totalCustomers: number;
  totalCrashes: number;
  totalReports?: number;
  totalDocs: number;
  anomaliesCount?: number;
  alertCount?: number;
  onLogout?: () => void;
}

export const AdminSidebar: React.FC<AdminSidebarProps> = ({
  activeTab,
  source,
  hasDashboardData,
  onSelectTab,
  totalCustomers,
  totalCrashes,
  totalReports = 0,
  totalDocs,
  anomaliesCount = 0,
  alertCount,
  onLogout
}) => {
  const [isCollapsed, setIsCollapsed] = React.useState(() => window.innerWidth < 1024);

  React.useEffect(() => {
    const handleResize = () => {
      if (window.innerWidth < 1024) {
        setIsCollapsed(true);
      } else {
        setIsCollapsed(false);
      }
    };

    handleResize();
    window.addEventListener('resize', handleResize);
    return () => window.removeEventListener('resize', handleResize);
  }, []);

  const navItems = [
    {
      id: 'overview' as AdminTab,
      label: 'Tổng quan hệ thống',
      icon: <BarChart3 className="w-4 h-4 shrink-0" />,
      badge: null,
    },
    {
      id: 'customers' as AdminTab,
      label: 'Khách hàng trên Firebase',
      icon: <Users className="w-4 h-4 shrink-0" />,
      badge: hasDashboardData ? totalCustomers.toString() : null,
    },
    {
      id: 'bug_reports' as AdminTab,
      label: 'Báo cáo sự cố người dùng',
      icon: <MessageSquareWarning className="w-4 h-4 shrink-0" />,
      badge: totalReports > 0 ? `${totalReports} tin` : null,
      badgeColor: totalReports > 0 ? 'bg-amber-500 text-white' : undefined,
    },
    {
      id: 'crash_logs' as AdminTab,
      label: 'Nhật ký lỗi (Crashlytics)',
      icon: <AlertOctagon className="w-4 h-4 shrink-0" />,
      badge: hasDashboardData ? `${totalCrashes} lỗi` : null,
      badgeColor: totalCrashes > 0 ? 'bg-rose-500 text-white' : 'bg-emerald-100 dark:bg-emerald-950/60 text-emerald-700 dark:text-emerald-400 border border-emerald-200 dark:border-emerald-800/50',
    },
    {
      id: 'database' as AdminTab,
      label: 'Duyệt Cloud Firestore',
      icon: <Database className="w-4 h-4 shrink-0" />,
      badge: hasDashboardData ? `${totalDocs} docs` : null,
    },
    {
      id: 'fleet' as AdminTab,
      label: 'Phần cứng & Thiết bị ESP32',
      icon: <Cpu className="w-4 h-4 shrink-0" />,
      badge: anomaliesCount > 0 ? `${anomaliesCount} dị thường` : null,
      badgeColor: 'bg-rose-500 text-white animate-pulse',
    },
    {
      id: 'backup_server' as AdminTab,
      label: 'Server Backup ZenHome',
      icon: <Server className="w-4 h-4 shrink-0" />,
      badge: null,
    },
    {
      id: 'activity' as AdminTab,
      label: 'Nhật ký quản trị',
      icon: <History className="size-4 shrink-0" />,
      badge: alertCount ? (alertCount > 99 ? '99+' : String(alertCount)) + ' · 24h' : null,
      badgeColor: 'bg-amber-100 text-amber-900 dark:bg-amber-300 dark:text-amber-950',
    },
    {
      id: 'admins' as AdminTab,
      label: 'Quản lý admin',
      icon: <UserCog className="size-4 shrink-0" />,
      badge: null,
    },
    {
      id: 'api_system' as AdminTab,
      label: 'Hệ thống REST API',
      icon: <Code2 className="w-4 h-4 shrink-0" />,
      badge: 'v1.0',
      badgeColor: 'bg-emerald-100 dark:bg-emerald-950/60 text-emerald-700 dark:text-emerald-400 border border-emerald-200 dark:border-emerald-800/50',
    },
  ];

  return (
    <motion.aside 
      animate={{ width: isCollapsed ? 80 : 288 }}
      transition={{ type: "spring", stiffness: 350, damping: 32 }}
      className="bg-white dark:bg-slate-900 border-r border-slate-200 dark:border-slate-800 text-slate-600 dark:text-slate-300 flex flex-col justify-between shrink-0 select-none relative group overflow-hidden"
    >
      
      {/* Brand & System Tag - Clickable to toggle collapse */}
      <div className="min-h-0 overflow-y-auto overflow-x-hidden">
        <button 
          onClick={() => setIsCollapsed(!isCollapsed)}
          className="w-full p-4 sm:p-5 border-b border-slate-200 dark:border-slate-800 flex items-center justify-between hover:bg-slate-50 dark:hover:bg-slate-800/50 transition-colors text-left focus:outline-none"
          title={isCollapsed ? "Mở rộng menu" : "Thu gọn menu"}
        >
          <div className="flex items-center gap-3 min-w-0">
            <motion.div 
              whileHover={{ rotate: 10, scale: 1.05 }}
              whileTap={{ scale: 0.92 }}
              className="w-10 h-10 shrink-0 drop-shadow-xs flex items-center justify-center relative"
            >
              <img 
                src="/zenhome_logo_real.png" 
                alt="ZenHome Admin" 
                className="w-full h-full object-contain"
              />
            </motion.div>
            <AnimatePresence>
              {!isCollapsed && (
                <motion.div 
                  initial={{ opacity: 0, x: -10 }}
                  animate={{ opacity: 1, x: 0 }}
                  exit={{ opacity: 0, x: -10 }}
                  transition={{ duration: 0.18 }}
                  className="min-w-0 flex-1"
                >
                  <div className="flex items-center gap-1.5">
                    <span className="font-extrabold text-base tracking-tight text-slate-900 dark:text-slate-50">
                      ZenHome
                    </span>
                    <span className="text-[10px] px-1.5 py-0.2 rounded font-mono font-bold bg-indigo-100 dark:bg-indigo-900/60 text-indigo-700 dark:text-indigo-300 border border-indigo-200 dark:border-indigo-800/50">
                      ADMIN
                    </span>
                  </div>
                  <div className="text-xs text-slate-500 dark:text-slate-400 font-medium truncate">
                    Quản trị nhà thông minh
                  </div>
                </motion.div>
              )}
            </AnimatePresence>
          </div>

          <div className="hidden sm:flex text-slate-400 hover:text-slate-600 dark:hover:text-slate-200 p-1">
            {isCollapsed ? <ChevronRight className="w-4 h-4" /> : <ChevronLeft className="w-4 h-4" />}
          </div>
        </button>

        {!isCollapsed && (
          <div className="mx-3 mt-3 rounded-xl border border-slate-200 bg-slate-50 px-3 py-2 text-xs dark:border-slate-800 dark:bg-slate-950/70">
            <span className="block text-slate-500 dark:text-slate-400">Nguồn dữ liệu</span>
            <span className="mt-1 block font-semibold text-indigo-700 dark:text-indigo-300">
              {activeTab === 'activity' || activeTab === 'admins' ? 'SQLite trên máy chủ'
                : source === 'emulator' ? 'Firestore giả lập'
                : source === 'cloud' ? 'Cloud Firestore' : 'Chưa xác định'}
            </span>
          </div>
        )}

        {/* Navigation list with Animate UI Spring Floating Pill */}
        <div className="px-3 py-3 space-y-1">
          {!isCollapsed && (
            <div className="px-3 pb-1 text-[10px] font-bold text-slate-400 dark:text-slate-500 uppercase tracking-wider">
              Quản trị Vận hành & Dữ liệu
            </div>
          )}

          {navItems.map((item) => {
            const isActive = activeTab === item.id;
            return (
              <motion.a
                key={item.id}
                href={getPathForTab(item.id)}
                aria-label={item.label}
                aria-current={isActive ? 'page' : undefined}
                onClick={(e) => {
                  e.preventDefault();
                  if (window.innerWidth < 1024) setIsCollapsed(true);
                  onSelectTab(item.id);
                }}
                whileHover={{ x: 2 }}
                whileTap={{ scale: 0.98 }}
                title={item.id === 'activity' && alertCount ? alertCount + ' cảnh báo trong 24 giờ qua' : isCollapsed ? item.label : undefined}
                className={`relative w-full flex items-center justify-between px-3 py-2.5 rounded-xl text-xs font-semibold transition-colors ${
                  isActive
                    ? 'text-white'
                    : 'text-slate-600 dark:text-slate-300 hover:text-slate-900 dark:hover:text-white hover:bg-slate-100/80 dark:hover:bg-slate-800/60'
                }`}
              >
                {/* Animate UI Spring Active Floating Backdrop Indicator */}
                {isActive && (
                  <motion.div
                    layoutId="sidebar-active-tab-indicator"
                    className="absolute inset-0 rounded-xl bg-gradient-to-r from-indigo-600 to-indigo-700 shadow-md shadow-indigo-900/30 -z-0"
                    transition={{ type: "spring", stiffness: 450, damping: 35 }}
                  />
                )}

                <div className="relative z-10 flex items-center gap-2.5 min-w-0">
                  <span className={isActive ? 'text-white' : 'text-slate-500 dark:text-slate-400'}>
                    {item.icon}
                  </span>
                  {!isCollapsed && (
                    <span className="truncate">{item.label}</span>
                  )}
                </div>

                {item.id === 'activity' && isCollapsed && !!alertCount &&
                  <span aria-hidden className="absolute right-2 top-1.5 z-10 size-2 rounded-full bg-amber-400 ring-1 ring-amber-800" />}
                {item.badge && !isCollapsed && (
                  <span className={`relative z-10 text-[10px] px-2 py-0.5 rounded-full font-bold font-mono shrink-0 ml-1.5 transition-colors ${
                    item.badgeColor || (isActive ? 'bg-white/20 text-white' : 'bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300')
                  }`}>
                    {item.badge}
                  </span>
                )}
              </motion.a>
            );
          })}
        </div>
      </div>

      {onLogout && (
        <button onClick={onLogout} aria-label="Khóa phiên quản trị" title="Khóa phiên quản trị"
          className={`flex shrink-0 items-center gap-2 border-t border-slate-200 p-4 text-xs font-semibold hover:bg-slate-50 dark:border-slate-800 dark:hover:bg-slate-800 ${isCollapsed ? 'justify-center' : ''}`}>
          <LogOut aria-hidden className="size-4" />
          {!isCollapsed && 'Khóa phiên quản trị'}
        </button>
      )}

    </motion.aside>
  );
};
