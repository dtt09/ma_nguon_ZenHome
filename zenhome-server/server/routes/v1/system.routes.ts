import { observeActivity, adminActivity, systemAction, intrusion } from '../../middlewares/adminActivity';
import { Router, Request, Response } from 'express';
import { state, serverLogs, addLog } from '../../zenhomeState';
import { cleanJunkAccounts, sendCommandWithRetry } from '../../zenhomeWorker';
import { getCurrentServerConfig, syncServerConfigToFirestore } from '../../core/networkSync';
import { getDb } from '../../core/database';
import { createStoreProbe, scheduleHealth, serverLogHandler } from '../../core/operations';
import { sessionHealth } from '../../core/sessionJournal';
import { client as mqttClient } from '../../core/mqtt';
import { db, FieldValue } from '../../core/firebase';
import { sendAppVersionUpdateFCM } from '../../core/notifications';
import { AppVersionError, appVersionRevision, saveAppVersion } from '../../core/appVersion';
import { requireAdminAuth, requireAuth, authenticateToken, requireRole } from '../../middlewares/auth';
import { diagnoseCrashWithAi } from '../../core/aiDiagnostics';
import { createDashboardReader, dashboardDevices, type DashboardReadIssue } from '../../core/dashboardReads';
import { applyCrashBatch } from '../../core/crashBatch';

export const systemRouter = Router();

// ==========================================
// ZH-CRIT-01: DANH SÁCH BẢO VỆ CÁC BẢNG DỌN DẸP HỆ THỐNG AN TOÀN
// ==========================================
const ALLOWED_CLEANUP_COLLECTIONS = ['system_telemetry', 'temporary_logs'];

/**
 * @route   POST /api/v1/system/maintenance/cleanup
 * @desc    Dọn dẹp các collection hệ thống an toàn (ZH-CRIT-01)
 *          Bắt buộc xác thực authenticateToken và vai trò Quản trị viên/Chủ nhà
 */
systemRouter.post('/maintenance/cleanup', authenticateToken, requireRole(['owner', 'admin']),
  observeActivity(req => req.user?.role === 'admin' ? 'system.maintenance' : undefined), async (req: Request, res: Response) => {
  try {
    const { collectionName, olderThanDays = 30 } = req.body;
    if (!collectionName || !ALLOWED_CLEANUP_COLLECTIONS.includes(collectionName)) {
      return res.status(400).json({
        success: false,
        error: `Chỉ cho phép dọn dẹp các collection an toàn: ${ALLOWED_CLEANUP_COLLECTIONS.join(', ')}`,
      });
    }

    if (!db) {
      return res.status(503).json({ success: false, error: 'Cơ sở dữ liệu Firestore chưa kết nối.' });
    }

    const cutoffDate = new Date(Date.now() - Number(olderThanDays) * 24 * 60 * 60 * 1000);
    const snap = await db.collection(collectionName).where('timestamp', '<', cutoffDate).limit(200).get();
    let deletedCount = 0;
    if (!snap.empty) {
      const batch = db.batch();
      snap.docs.forEach(d => {
        batch.delete(d.ref);
        deletedCount++;
      });
      await batch.commit();
    }

    addLog('[CLEANUP]', `Đã dọn dẹp ${deletedCount} bản ghi cũ trong collection an toàn '${collectionName}'`, 'info');
    res.json({
      success: true,
      message: `Đã dọn dẹp ${deletedCount} bản ghi cũ trong '${collectionName}'.`,
      deletedCount,
      collection: collectionName,
    });
  } catch (e: any) {
    res.status(500).json({ success: false, error: e.message });
  }
});

/**
 * @route   GET /api/v1/system/server-config
 * @desc    Lấy cấu hình địa chỉ IP máy chủ và đường dẫn APK trực tiếp thời gian thực
 */
systemRouter.get('/server-config', (req: Request, res: Response) => {
  res.json({
    success: true,
    data: getCurrentServerConfig(),
  });
});

/**
 * @route   POST /api/v1/system/sync-ip
 * @desc    Chủ động kích hoạt đồng bộ IP máy chủ lên Database ngay lập tức (Yêu cầu Admin Auth)
 */
systemRouter.post('/sync-ip', observeActivity('system.sync'), requireAdminAuth, async (req: Request, res: Response) => {
  const PORT = process.env.PORT ? parseInt(process.env.PORT, 10) : 5000;
  const config = await syncServerConfigToFirestore(PORT);
  res.json({
    success: true,
    message: `Đã đồng bộ IP máy chủ (${config.localIp}:${PORT}) lên Cloud Firestore.`,
    data: config,
  });
});

/**
 * @route   GET /api/v1/system/health
 * @desc    Kiểm tra tình trạng sống (Health check) của Server
 */
systemRouter.get('/health', (req: Request, res: Response) => {
  res.json({
    status: 'healthy',
    server: 'ZenHome Dedicated Backend & API Server',
    uptimeSeconds: Math.floor(process.uptime()),
    timestamp: new Date().toISOString(),
  });
});

/**
 * @route   GET /api/v1/system/state
 * @desc    Lấy trạng thái chi tiết của các bộ đệm RAM (pendingTasks, activeTimers, activeSchedules) (Yêu cầu Xác thực)
 */
systemRouter.get('/state', requireAdminAuth, (req: Request, res: Response) => {
  const sanitizedPendingTasks: Record<string, any> = {};
  for (const [key, item] of Object.entries(state.pendingTasks || {})) {
    sanitizedPendingTasks[key] = {
      targetState: item.targetState,
      source: item.source || 'action',
      retryCount: item.retryCount || 0,
      startedAt: item.startedAt,
    };
  }

  const sanitizedActiveTimers: Record<string, any> = {};
  for (const [key] of Object.entries(state.activeTimers || {})) {
    sanitizedActiveTimers[key] = {
      timerKey: key,
      baseTopic: key.replace(/_(on|off)$/, ''),
      action: key.endsWith('_on') ? '1' : '0',
      type: key.endsWith('_on') ? 'BẬT' : 'TẮT',
    };
  }

  res.json({
    success: true,
    uptime: Math.floor(process.uptime()),
    pendingTasksCount: Object.keys(sanitizedPendingTasks).length,
    pendingTasks: sanitizedPendingTasks,
    activeTimersCount: Object.keys(sanitizedActiveTimers).length,
    activeTimers: sanitizedActiveTimers,
    activeSchedulesCount: Object.keys(state.activeSchedules || {}).length,
    activeSchedules: state.activeSchedules,
    timestamp: new Date().toISOString(),
  });
});

/**
 * @route   GET /api/v1/system/logs
 * @desc    Lấy danh sách nhật ký sự kiện thời gian thực của máy chủ (Yêu cầu Admin Auth)
 */
systemRouter.get('/logs', requireAdminAuth, (req: Request, res: Response) => {
  const limit = parseInt((req.query.limit as string) || '150', 10);
  res.json({
    success: true,
    totalLogs: serverLogs.length,
    logs: serverLogs.slice(-limit),
    timestamp: new Date().toISOString(),
  });
});

/**
 * @route   POST /api/v1/system/clear-logs
 * @desc    Xóa trắng bộ đệm nhật ký hệ thống (Yêu cầu Admin Auth)
 */
systemRouter.post('/clear-logs', observeActivity('system.clear'), requireAdminAuth, (req: Request, res: Response) => {
  serverLogs.length = 0;
  addLog('[BACKEND]', 'Đã xóa trắng nhật ký màn hình thông qua API.', 'info');
  res.json({
    success: true,
    message: 'Đã xóa trắng nhật ký hệ thống thành công.',
    timestamp: new Date().toISOString(),
  });
});

/**
 * @route   POST /api/v1/system/action
 * @desc    Kích hoạt hành động bảo trì hệ thống (clean_junk, restart_server) (Yêu cầu Admin Auth)
 */
systemRouter.post('/action', observeActivity(systemAction), requireAdminAuth, async (req: Request, res: Response) => {
  const { action, payload } = req.body;

  if (action === 'clean_junk') {
    cleanJunkAccounts();
    return res.json({ success: true, message: 'Đã kích hoạt tác vụ quét và dọn dẹp tài khoản rác ngầm.' });
  }

  if (action === 'test_command') {
    const topic = payload?.topic || 'Dtthuat/ESP32_MAC/phong_khach/den_tran';
    const stateVal = payload?.state || '1';
    if (!await sendCommandWithRetry(topic, stateVal, 'api_test_command')) return res.sendStatus(503);
    return res.json({ success: true, message: `Đã gửi lệnh điều khiển thử nghiệm tới ${topic} -> ${stateVal}` });
  }

  if (action === 'restart_server') {
    addLog('[BACKEND]', '⚠ Đã nhận lệnh Restart từ API. Đang tắt máy chủ để tiến trình tự khởi động lại...', 'warn');
    setTimeout(() => {
      process.exit(1);
    }, 1200);
    return res.json({ success: true, message: 'Đã phát tín hiệu khởi động lại Server.' });
  }

  res.status(400).json({ success: false, error: 'Hành động không hợp lệ' });
});

// ==========================================
// QUẢN LÝ CẬP NHẬT PHIÊN BẢN ỨNG DỤNG DI ĐỘNG (APP VERSION OTA)
// ==========================================
const appVersionData = {
  latestVersion: "1.9.0",
  latestBuildNumber: 210,
  minVersion: "1.8.0",
  minBuildNumber: 180,
  titleVi: "Bản Cập Nhật ZenHome v1.9.0 (Enterprise Security, SPKI Pinning & Edge Anomaly Watchdog)",
  titleEn: "ZenHome Update v1.9.0 (Enterprise Security, SPKI Pinning & Edge Anomaly Watchdog)",
  releaseNotesVi: "• Bảo mật cấp Doanh nghiệp: Tích hợp SPKI Certificate Pinning chống nghe lén MITM trên cổng MQTTS 8883.\n• Mobile RASP: Giám sát toàn vẹn thiết bị theo thời gian thực (phát hiện Root, Jailbreak, Emulator, Debug mode).\n• Trí tuệ Cạnh: Tiếp nhận cảnh báo khẩn cấp Dị thường tiếp điểm rơ-le (Relay Chattering) và tự động khóa an toàn UI.\n• Tối ưu hóa bộ nhớ: Triệt tiêu rò rỉ bộ nhớ đa tab, bảo vệ mật khẩu/token in-memory và nâng cấp mã hóa AES-256 an toàn.",
  releaseNotesEn: "• Enterprise-Grade Security: Integrated SPKI Certificate Pinning against MITM on MQTTS Port 8883.\n• Mobile RASP: Real-time device integrity monitoring (Root, Jailbreak, Emulator, Debug mode detection).\n• Edge Intelligence: Instant emergency alerts for Relay Chattering anomalies with protective UI lockout.\n• Memory Optimization: Multi-tab memory leak mitigation, masked in-memory credentials, and hardened AES-256 encryption.",
  downloadUrl: "https://github.com/dtt09/ma_nguon_ZenHome/releases/latest/download/ZenHome_Release.apk",
  directApkUrl: "https://github.com/dtt09/ma_nguon_ZenHome/releases/latest/download/ZenHome_Release.apk",
  isForceUpdate: false,
  publishedAt: new Date().toISOString(),
};

/**
 * @route   GET /api/v1/system/app-version
 * @desc    Lấy thông tin phiên bản ứng dụng di động mới nhất
 */
systemRouter.get('/app-version', async (_req: Request, res: Response) => {
  res.set('Cache-Control', 'no-store');
  try {
    const snap = await db.collection('system_config').doc('app_version').get();
    return res.json({ success: true, data: snap.data() ?? appVersionData, revision: appVersionRevision(snap) });
  } catch {
    return res.status(503).json({ success: false, message: 'Không thể đọc phiên bản hiện tại từ Firestore.' });
  }
});

/**
 * @route   POST /api/v1/system/app-version
 * @desc    Cập nhật và phát hành phiên bản mới từ Web Admin (Yêu cầu Admin Auth)
 */
systemRouter.post('/app-version', observeActivity('release.app'), requireAdminAuth, async (req: Request, res: Response) => {
  let saved;
  try {
    saved = await saveAppVersion(db, appVersionData, req.body);
  } catch (error) {
    if (error instanceof AppVersionError) {
      return res.status(error.status).json({ success: false, message: error.message });
    }
    return res.status(503).json({ success: false, message: 'Không xác nhận được việc lưu phiên bản. Hãy tải lại để kiểm tra.' });
  }

  // Firestore may retry the transaction. Notify only after a successful commit.
  invalidateDashboardCache();
  void sendAppVersionUpdateFCM(saved).catch(error => console.error('[FCM ERROR]', error));
  addLog('[SYSTEM]', `Đã lưu bản cập nhật v${saved.latestVersion} (Build ${saved.latestBuildNumber}).`, 'info');
  return res.json({ success: true, message: 'Đã lưu phiên bản. Thông báo được xử lý riêng.', data: saved });
});

// ==========================================
// ĐỒNG BỘ HÓA NHẬT KÝ SỰ CỐ (CRASHLYTICS & FIRESTORE REALTIME BRIDGE)
// ==========================================

/**
 * @route   GET /api/v1/system/crash-logs
 * @desc    Lấy danh sách nhật ký sự cố runtime từ Firestore
 */
systemRouter.get('/crash-logs', authenticateToken, requireRole(['admin']), async (req: Request, res: Response) => {
  try {
    const limit = parseInt((req.query.limit as string) || '100', 10);
    if (!db) {
      return res.json({ success: true, crashLogs: [] });
    }

    const snap = await db.collection('crash_logs').orderBy('timestamp', 'desc').limit(limit).get();
    const logs: any[] = [];
    snap.forEach(doc => {
      const data = doc.data();
      logs.push({
        id: doc.id,
        userId: data.userId || 'Hệ thống',
        userName: data.userName || data.userId || 'Người dùng',
        userEmail: data.userEmail || '',
        timestamp: data.timestamp ? (data.timestamp.toDate ? data.timestamp.toDate().toLocaleString('vi-VN') : new Date(data.timestamp).toLocaleString('vi-VN')) : 'Chưa cập nhật',
        errorTitle: data.errorTitle || 'Lỗi runtime',
        errorMessage: data.errorMessage || '',
        severity: data.severity || 'error',
        stackTrace: data.stackTrace || '',
        deviceModel: data.deviceModel || 'N/A',
        osVersion: data.osVersion || 'N/A',
        appVersion: data.appVersion || 'N/A',
        isResolved: data.isResolved ?? false,
        raw: data,
      });
    });

    res.json({ success: true, total: logs.length, crashLogs: logs });
  } catch (e: any) {
    res.status(500).json({ success: false, error: e.message });
  }
});

/**
 * @route   POST /api/v1/system/crash-logs
 * @desc    Tiếp nhận crash log từ ứng dụng Flutter di động hoặc Web Admin và ghi vào Firestore
 */
systemRouter.post('/crash-logs', async (req: Request, res: Response) => {
  try {
    const {
      userId = 'guest',
      userName = 'Người dùng ZenHome',
      userEmail = '',
      errorTitle = 'Lỗi không xác định',
      errorMessage = '',
      stackTrace = '',
      severity = 'error',
      deviceModel = 'Thiết bị di động',
      osVersion = 'OS',
      appVersion = '1.7.9',
      buildNumber = 179,
      reason = '',
      source = 'api',
    } = req.body;

    const crashPayload = {
      userId,
      userName,
      userEmail,
      errorTitle,
      errorMessage,
      stackTrace,
      severity,
      deviceModel,
      osVersion,
      appVersion,
      buildNumber: Number(buildNumber) || 179,
      reason,
      source,
      isResolved: false,
      createdAt: new Date().toISOString(),
      timestamp: FieldValue ? FieldValue.serverTimestamp() : new Date(),
    };

    let docId = `crash_${Date.now()}`;
    if (db) {
      const ref = await db.collection('crash_logs').add(crashPayload);
      docId = ref.id;

      if (userId && userId !== 'guest' && userId !== 'unauthenticated') {
        try {
          await db.collection('users').doc(userId).collection('crash_logs').doc(docId).set(crashPayload);
        } catch (_) {}
      }
    }

    invalidateDashboardCache();
    addLog('[CRASH-REPORT]', `⚡ Ghi nhận sự cố [${severity.toUpperCase()}]: ${errorTitle} (${deviceModel} - ${userName})`, 'error');
    res.json({ success: true, message: 'Đã lưu bản ghi sự cố thành công.', id: docId });
  } catch (e: any) {
    res.status(500).json({ success: false, error: e.message });
  }
});

/**
 * @route   PATCH /api/v1/system/crash-logs/:id/resolve
 * @desc    Cập nhật trạng thái giải quyết của crash log (Bắt buộc Admin Auth - ZH-CRIT-01)
 */
function crashRef(id: string, requested?: unknown) {
  if (requested === undefined || requested === 'crash_logs/' + id) return db.collection('crash_logs').doc(id);
  if (typeof requested !== 'string') return null;
  const parts = requested.split('/');
  if (parts.length !== 4 || parts[0] !== 'users' || parts[2] !== 'crash_logs' || parts[3] !== id || !/^[A-Za-z0-9_@.-]+$/.test(parts[1])) return null;
  return db.collection('users').doc(parts[1]).collection('crash_logs').doc(id);
}

systemRouter.patch('/crash-logs/:id/resolve', observeActivity('support.crashUpdate'), requireAdminAuth, async (req: Request, res: Response) => {
  try {
    const id = String(req.params.id).replace(/[^a-zA-Z0-9_-]/g, '');
    const { isResolved = true } = req.body;

    if (!id) {
      return res.status(400).json({ success: false, error: 'Mã định danh sự cố không hợp lệ.' });
    }

    if (!db) return res.status(503).json({ success: false, error: 'Firestore chưa kết nối.' });
    // ZH-CRIT-01: Tuyệt đối không cho phép truyền customPath tùy tiện, chỉ update trong collection crash_logs
    const ref = crashRef(id, req.body?.path);
    if (!ref) return res.sendStatus(400);
    await ref.update({
      isResolved: Boolean(isResolved),
      resolvedAt: isResolved ? new Date().toISOString() : null,
      resolvedBy: isResolved ? req.user?.uid || 'admin' : null,
    });

    invalidateDashboardCache();
    addLog('[CRASH-RESOLVE]', `Đã cập nhật trạng thái lỗi ${id} -> ${isResolved ? 'ĐÃ KHẮC PHỤC' : 'CHƯA XỬ LÝ'}`, 'info');
    res.json({ success: true, id, isResolved: Boolean(isResolved) });
  } catch (e: any) {
    res.status(500).json({ success: false, error: e.message });
  }
});

/**
 * @route   DELETE /api/v1/system/crash-logs/:id
 * @desc    Xóa bản ghi crash log khỏi Firestore (Bắt buộc Admin Auth - ZH-CRIT-01)
 */
systemRouter.delete('/crash-logs/:id', observeActivity('support.crashDelete'), requireAdminAuth, async (req: Request, res: Response) => {
  try {
    const id = String(req.params.id).replace(/[^a-zA-Z0-9_-]/g, '');
    if (!id) {
      return res.status(400).json({ success: false, error: 'Mã định danh sự cố không hợp lệ.' });
    }

    if (!db) return res.status(503).json({ success: false, error: 'Firestore chưa kết nối.' });
    // ZH-CRIT-01: Tuyệt đối không cho phép truyền customPath tùy tiện, chỉ xóa trong collection crash_logs
    const ref = crashRef(id, req.body?.path);
    if (!ref) return res.sendStatus(400);
    await ref.delete();

    invalidateDashboardCache();
    addLog('[CRASH-DELETE]', `Đã xóa bản ghi lỗi ${id}`, 'info');
    res.json({ success: true, message: `Đã xóa bản ghi ${id} thành công.` });
  } catch (e: any) {
    res.status(500).json({ success: false, error: e.message });
  }
});

/**
 * @route   POST /api/v1/system/crash-logs/test
 * @desc    Tạo bản ghi sự cố mô phỏng kiểm tra luồng Crashlytics & Firestore Realtime
 */
systemRouter.post('/crash-logs/test', observeActivity('support.crashTest'), authenticateToken, requireRole(['admin']), async (req: Request, res: Response) => {
  try {
    const testCrash = {
      userId: 'admin_test',
      userName: 'ZenHome Administrator',
      userEmail: 'admin@zenhome.io',
      errorTitle: 'ZenHomeTestException: Kiểm thử đồng bộ Crashlytics Realtime',
      errorMessage: 'Lỗi mô phỏng từ Hệ thống để xác nhận luồng Crashlytics & Cloud Firestore hoạt động ổn định.',
      stackTrace: '#0   AdminConsole.triggerTestCrash (admin_dashboard.ts:42)\n#1   SystemController.handleTestCrash (system.routes.ts:310)\n#2   Express.dispatch (router.js:150)',
      severity: 'fatal',
      deviceModel: 'ZenHome Test Platform',
      osVersion: 'Test Runtime Environment',
      appVersion: '1.7.9',
      buildNumber: 179,
      isResolved: false,
      source: 'server_test',
      createdAt: new Date().toISOString(),
      timestamp: FieldValue ? FieldValue.serverTimestamp() : new Date(),
    };

    if (!db) return res.status(503).json({ success: false, error: 'Firestore chưa kết nối.' });
    const { id: docId } = await db.collection('crash_logs').add(testCrash);
    invalidateDashboardCache();

    addLog('[CRASH-TEST]', '🧪 Đã kích hoạt bản ghi lỗi thử nghiệm thành công.', 'warn');
    res.json({ success: true, message: 'Đã tạo bản ghi kiểm thử Crashlytics thành công!', id: docId, data: testCrash });
  } catch (e: any) {
    res.status(500).json({ success: false, error: e.message });
  }
});

function sanitizeTimestamp(val: any): string {
  if (!val) return 'Chưa cập nhật';
  if (typeof val?.toDate === 'function') {
    return val.toDate().toLocaleString('vi-VN');
  }
  if (typeof val === 'object') {
    const sec = val._seconds ?? val.seconds;
    if (typeof sec === 'number') {
      return new Date(sec * 1000).toLocaleString('vi-VN');
    }
    return 'Chưa cập nhật';
  }
  if (typeof val === 'string') {
    if (val.includes('T') || val.includes('-')) {
      const d = new Date(val);
      if (!isNaN(d.getTime())) return d.toLocaleString('vi-VN');
    }
    return val;
  }
  if (typeof val === 'number') {
    return new Date(val).toLocaleString('vi-VN');
  }
  return String(val);
}

const dashboardReader = createDashboardReader(fetchFullDashboardData);

export function invalidateDashboardCache(): void {
  dashboardReader.invalidate();
}

/**
 * Hàm thực thi đồng bộ dữ liệu toàn diện từ Cloud Firestore
 */
async function fetchFullDashboardData() {
  const readIssues = new Set<DashboardReadIssue>();
  const fetchedCustomers: any[] = [];
  const rawDocsList: any[] = [];
  let totalSessionsCount = 0;
  let totalDevicesCount = 0;
  const allCrashes: any[] = [];
  const allReports: any[] = [];

  if (db) {
    // 1. Lấy danh sách toàn bộ người dùng
    const usersSnap = await db.collection('users').get();
    for (const uDoc of usersSnap.docs) {
      const profile = uDoc.data();
      const fields = ['uid', 'displayName', 'email', 'phoneNumber', 'macAddress', 'createdAt', 'devices', 'rooms', 'language', 'isSubHome', 'homeName'];
      const uData: Record<string, any> = Object.fromEntries(fields.filter(key => profile[key] !== undefined).map(key => [key, profile[key]]));
      const userId = uDoc.id;

      rawDocsList.push({
        collection: 'users',
        id: userId,
        path: `users/${userId}`,
        data: uData,
        updatedAt: sanitizeTimestamp(uData.createdAt),
        sizeBytes: JSON.stringify(uData).length,
      });

      // Sessions subcollection
      const sessions: any[] = [];
      try {
        const sessSnap = await uDoc.ref.collection('sessions').get();
        sessSnap.forEach(sDoc => {
          const session = sDoc.data();
          const fields = ['deviceName', 'os', 'location', 'isActive', 'isTrusted', 'lastLogin', 'firstSeen', 'lastAccess', 'appVersion', 'buildNumber'];
          const sData: Record<string, any> = Object.fromEntries(fields.filter(key => session[key] !== undefined).map(key => [key, session[key]]));
          totalSessionsCount++;
          rawDocsList.push({
            collection: `users/${userId}/sessions`,
            id: sDoc.id,
            path: `users/${userId}/sessions/${sDoc.id}`,
            data: sData,
            updatedAt: sanitizeTimestamp(sData.lastAccess || sData.lastLogin),
            sizeBytes: JSON.stringify(sData).length,
          });
          sessions.push({
            id: sDoc.id,
            deviceName: sData.deviceName || 'Không rõ thiết bị',
            os: sData.os || 'Android/iOS',
            location: sData.location || 'Chưa cập nhật',
            isActive: sData.isActive ?? true,
            isTrusted: sData.isTrusted ?? true,
            fcmToken: sData.fcmToken || 'Chưa tạo',
            lastLogin: sanitizeTimestamp(sData.lastLogin),
            firstSeen: sanitizeTimestamp(sData.firstSeen),
            lastAccess: sanitizeTimestamp(sData.lastAccess),
            appVersion: sData.appVersion || undefined,
            buildNumber: sData.buildNumber || undefined,
            raw: sData,
          });
        });
      } catch { readIssues.add('sessions'); }

      // Crash logs subcollection
      try {
        const uCrashSnap = await uDoc.ref.collection('crash_logs').get();
        uCrashSnap.forEach(cDoc => {
          const cData = cDoc.data();
          allCrashes.push({
            id: cDoc.id,
            path: `users/${userId}/crash_logs/${cDoc.id}`,
            userId,
            userName: uData.displayName || userId,
            userEmail: uData.email || '',
            timestamp: sanitizeTimestamp(cData.timestamp || cData.createdAt),
            errorTitle: cData.errorTitle || 'Ngoại lệ không xác định',
            errorMessage: cData.errorMessage || String(cData),
            severity: cData.severity || 'error',
            stackTrace: cData.stackTrace || '',
            deviceModel: cData.deviceModel || sessions[0]?.deviceName || 'Thiết bị di động',
            osVersion: cData.osVersion || sessions[0]?.os || 'OS',
            appVersion: cData.appVersion || '1.7.14',
            source: cData.source || 'flutter_app',
            isResolved: cData.isResolved ?? false,
            raw: cData,
          });
        });
      } catch { readIssues.add('crash_logs'); }

      const parsedDevices = dashboardDevices(uData.devices, readIssues, 45);
      totalDevicesCount += parsedDevices.length;

      fetchedCustomers.push({
        id: userId,
        homeKind: uData.isSubHome === true ? 'secondary' : 'primary',
        uid: uData.uid || userId,
        displayName: uData.displayName || userId,
        email: uData.email || 'Không có email',
        phoneNumber: uData.phoneNumber || 'Chưa cập nhật',
        macAddress: uData.macAddress || 'Chưa liên kết',
        createdAt: sanitizeTimestamp(uData.createdAt),
        devices: parsedDevices,
        sessions,
        crashLogs: allCrashes.filter(c => c.userId === userId),
        rawDoc: uData,
      });
    }

    // 2. Top-level crash_logs
    try {
      const topCrashSnap = await db.collection('crash_logs').orderBy('timestamp', 'desc').limit(100).get();
      topCrashSnap.forEach(cd => {
        const cdData = cd.data();
        if (!allCrashes.some(c => c.id === cd.id)) {
          allCrashes.push({
            id: cd.id,
            path: `crash_logs/${cd.id}`,
            userId: cdData.userId || 'Hệ thống',
            userName: cdData.userName || cdData.userId || 'Người dùng',
            userEmail: cdData.userEmail || '',
            timestamp: sanitizeTimestamp(cdData.timestamp || cdData.createdAt),
            errorTitle: cdData.errorTitle || 'Lỗi hệ thống',
            errorMessage: cdData.errorMessage || '',
            severity: cdData.severity || 'error',
            stackTrace: cdData.stackTrace || '',
            deviceModel: cdData.deviceModel || 'N/A',
            osVersion: cdData.osVersion || 'N/A',
            appVersion: cdData.appVersion || '1.7.14',
            source: cdData.source || 'flutter_app',
            isResolved: cdData.isResolved ?? false,
            raw: cdData,
          });
        }
      });
    } catch { readIssues.add('crash_logs'); }

    // 3. Top-level bug_reports
    try {
      const repSnap = await db.collection('bug_reports').get();
      repSnap.forEach(rd => {
        const rData = rd.data();
        rawDocsList.push({
          collection: 'bug_reports',
          id: rd.id,
          path: `bug_reports/${rd.id}`,
          data: rData,
          updatedAt: sanitizeTimestamp(rData.createdAt),
          sizeBytes: JSON.stringify(rData).length,
        });
        allReports.push({
          id: rd.id,
          userId: rData.userId || 'Ẩn danh',
          authorName: rData.authorName || 'Người dùng ZenHome',
          contactInfo: rData.contactInfo || 'Chưa cung cấp',
          category: rData.category || 'other',
          title: rData.title || 'Báo cáo sự cố',
          description: rData.description || '',
          deviceModel: rData.deviceModel || 'N/A',
          appVersion: rData.appVersion || 'N/A',
          buildNumber: rData.buildNumber,
          status: rData.status || 'open',
          createdAt: sanitizeTimestamp(rData.createdAt),
          raw: rData,
        });
      });
    } catch { readIssues.add('bug_reports'); }
  } else {
    throw new Error('Firestore unavailable');
  }

  let latestAppVersion: string | undefined;
  let latestBuildNumber: number | undefined;
  try {
    if (db) {
      const verSnap = await db.collection('system_config').doc('app_version').get();
      if (verSnap.exists && verSnap.data()) {
        const vData = verSnap.data()!;
        if (typeof vData.latestVersion === 'string' && vData.latestVersion.trim()) {
          latestAppVersion = 'v' + vData.latestVersion.trim().replace(/^v/i, '');
        }
        const build = Number(vData.latestBuildNumber);
        if (Number.isSafeInteger(build) && build > 0) latestBuildNumber = build;
      }
    }
  } catch { readIssues.add('app_version'); }

  const stats = {
    totalCustomers: new Set(fetchedCustomers.map(home => home.rawDoc.uid).filter(Boolean)).size,
    totalHomes: fetchedCustomers.length,
    totalSessions: totalSessionsCount,
    totalDevices: totalDevicesCount,
    totalCrashes: allCrashes.length,
    totalReports: allReports.length,
    onlineEspCount: fetchedCustomers.filter(c => c.macAddress && c.macAddress !== 'Chưa liên kết').length,
    latestAppVersion,
    latestBuildNumber,
  };

  return {
    success: true,
    readIssues: [...readIssues],
    customers: fetchedCustomers,
    crashLogs: allCrashes,
    bugReports: allReports,
    databaseDocs: rawDocsList,
    stats,
  };
}

/**
 * @route   GET /api/v1/system/dashboard-sync
 * @desc    Đồng bộ dữ liệu quản trị toàn diện (Users, Sessions, Devices, Crash Logs, Bug Reports) cho Web Admin
 *          Được bảo vệ bởi bộ đệm in-memory (4s TTL) và cơ chế khử trùng lặp Request (Deduplication)
 */
systemRouter.get('/dashboard-sync', requireAdminAuth, dashboardReader.sync);
systemRouter.get('/admin-activity', requireAdminAuth, adminActivity.list);
systemRouter.post('/intrusion/release', observeActivity('security.release'), requireAdminAuth, intrusion.release);
// Keep personal search terms out of request URLs and access logs.
systemRouter.post('/admin-activity/search', requireAdminAuth, adminActivity.list);
systemRouter.get('/activity-alerts', requireAdminAuth, adminActivity.totals);
systemRouter.get('/server-logs', requireAdminAuth, serverLogHandler(getDb));
const checkStore = createStoreProbe(() => db.collection('system_config').doc('app_version').get());
systemRouter.get('/operations-health', requireAdminAuth, async (_req, res) => {
  const firestore = await checkStore();
  const now = Date.now();
  const lastRun = state.cronStatus?.lastRunAt ?? null;
  res.set('Cache-Control', 'private, no-store').json({
    success: true, asOf: now, mqtt: Boolean(mqttClient.connected), firestore,
    sessions: sessionHealth.state, cron: scheduleHealth(lastRun, process.uptime(), now), lastRun,
  });
});

/**
 * @route   PATCH /api/v1/system/bug-reports/:id
 * @desc    Cập nhật trạng thái của bản ghi bug report
 */
systemRouter.patch('/bug-reports/:id', observeActivity('support.reportUpdate'), requireAdminAuth, async (req: Request, res: Response) => {
  try {
    const id = req.params.id as string;
    const { status = 'resolved' } = req.body;
    if (!db) return res.status(503).json({ success: false, error: 'Firestore chưa kết nối.' });
    await db.collection('bug_reports').doc(id).update({ status });
    invalidateDashboardCache();
    res.json({ success: true, id, status });
  } catch (e: any) {
    res.status(500).json({ success: false, error: e.message });
  }
});

/**
 * @route   DELETE /api/v1/system/bug-reports/:id
 * @desc    Xóa bản ghi bug report khỏi Firestore
 */
systemRouter.delete('/bug-reports/:id', observeActivity('support.reportDelete'), requireAdminAuth, async (req: Request, res: Response) => {
  try {
    const id = req.params.id as string;
    if (!db) return res.status(503).json({ success: false, error: 'Firestore chưa kết nối.' });
    await db.collection('bug_reports').doc(id).delete();
    invalidateDashboardCache();
    res.json({ success: true, message: `Đã xóa báo cáo sự cố ${id}` });
  } catch (e: any) {
    res.status(500).json({ success: false, error: e.message });
  }
});

/**
 * @route   POST /api/v1/system/ai-diagnose
 * @desc    Phân tích nguyên nhân sự cố bằng Trí tuệ Nhân tạo (AI Diagnostics)
 */
systemRouter.post('/ai-diagnose', observeActivity('support.diagnose'), requireAdminAuth, async (req: Request, res: Response) => {
  try {
    const { errorTitle, errorMessage, stackTrace, deviceModel, osVersion, appVersion, userId, userName } = req.body;
    const diagnosis = await diagnoseCrashWithAi({
      errorTitle,
      errorMessage,
      stackTrace,
      deviceModel,
      osVersion,
      appVersion,
      userId,
      userName,
    });
    res.json({ success: true, diagnosis });
  } catch (e: any) {
    res.status(500).json({ success: false, error: e.message });
  }
});

/**
 * @route   POST /api/v1/system/batch-resolve-crashes
 * @desc    Đánh dấu đã giải quyết hoặc xóa hàng loạt các lỗi đã được vá trong bản build mới
 */
systemRouter.post('/batch-resolve-crashes', observeActivity(req => req.body?.action === 'delete' ? 'support.batchDelete' : 'support.batchResolve'), requireAdminAuth, async (req: Request, res: Response) => {
  const { action = 'resolve', filterType } = req.body ?? {};
  if (!['resolve', 'delete'].includes(action) || !['all', 'socket', 'mqtt'].includes(filterType)) {
    return res.status(400).json({ success: false, error: 'Thao tác hoặc bộ lọc không hợp lệ.' });
  }
  if (!db) return res.status(503).json({ success: false, error: 'Firestore chưa kết nối.' });

  let modifiedCount = 0;
  try {
    await applyCrashBatch(db, action, filterType, count => {
      modifiedCount += count;
      invalidateDashboardCache();
    });
    addLog('[AI-CLEANUP]', `Đã ${action === 'delete' ? 'xóa' : 'đánh dấu khắc phục'} hàng loạt ${modifiedCount} bản ghi sự cố theo bộ lọc [${filterType}]`, 'info');
    res.json({ success: true, modifiedCount, message: `Đã xử lý ${modifiedCount} bản ghi sự cố.` });
  } catch {
    res.status(500).json({
      success: false, modifiedCount,
      error: `Xử lý chưa hoàn tất. Đã xác nhận ${modifiedCount} bản ghi. Vui lòng kiểm tra lại danh sách.`,
    });
  }
});
