import { displayLabel } from '../core/activityContext';
import rateLimit from 'express-rate-limit';
import { protectAdminRequests } from '../middlewares/adminStepUp';
import { observeActivity, legacyAction, intrusion } from '../middlewares/adminActivity';
import { signAdminSession } from '../core/passkeyService';
import { createAdminAccountsRouter } from './v1/adminAccounts.routes';
import { createTeamReports } from '../core/teamReports';
import { adminAccounts, ADMIN_SECRET, safeCompare } from '../middlewares/auth';
import { authorizeDeviceRequest } from '../core/deviceAuthorization';
import { Router, Request, Response } from 'express';
import { openApiSpec } from '../docs/openapiSpec';
import { renderSwaggerHtml } from '../docs/swaggerHtml';

// Import v1 routers
import { devicesRouter } from './v1/devices.routes';
import { scenesRouter } from './v1/scenes.routes';
import { schedulesRouter } from './v1/schedules.routes';
import { timersRouter } from './v1/timers.routes';
import { alertsRouter } from './v1/alerts.routes';
import { hubRouter } from './v1/hub.routes';
import { backupRouter, backupTransfers } from './v1/backup.routes';
import { systemRouter, invalidateDashboardCache } from './v1/system.routes';
import { usersRouter } from './v1/users.routes';
import { automationRecordsRouter } from './v1/automationRecords.routes';
import { createSubHome } from '../core/createSubHome';
import { HomeError } from '../core/homeMembership';
import { db } from '../core/firebase';
import { authRouter } from './v1/auth.routes';
import { identityRouter } from './v1/identity.routes';

// Existing state & worker imports for backwards compatibility
import { state, serverLogs, addLog, storedBackups, addBackup, BackupRecord } from '../zenhomeState';
import { cleanJunkAccounts, sendCommandWithRetry, executeDeleteAccountRequest } from '../zenhomeWorker';
import { requireAdminAuth, requireAuth } from '../middlewares/auth';
import { apiLimiter, actionLimiter } from '../middlewares/rateLimiter';
import { client as mqttClient } from '../core/mqtt';
import { getCpuMetrics, getRamMetrics, getDiskMetrics, formatUptimeString } from '../core/systemTelemetry';
import { createRealDatabaseBackup } from '../core/backupEngine';
export const apiRouter = Router();
apiRouter.use(intrusion.observe, protectAdminRequests);

// ==========================================
// TÀI LIỆU API (SWAGGER UI & OPENAPI SPEC)
// ==========================================
apiRouter.get('/docs', (req: Request, res: Response) => {
  res.setHeader('Content-Type', 'text/html');
  res.send(renderSwaggerHtml());
});

apiRouter.get('/v1/openapi.json', (req: Request, res: Response) => {
  res.json(openApiSpec);
});

// ==========================================
// GẮN CÁC PHÂN HỆ API CHUẨN V1 (MODULAR REST API)
// ==========================================
apiRouter.use('/v1/admin-accounts', apiLimiter, createAdminAccountsRouter({
  store: adminAccounts, authorize: requireAdminAuth, reports: createTeamReports(db, invalidateDashboardCache),
}));
apiRouter.use('/v1/devices', apiLimiter, devicesRouter);
apiRouter.use('/v1/scenes', apiLimiter, scenesRouter);
apiRouter.use('/v1/schedules', apiLimiter, schedulesRouter);
apiRouter.use('/v1/timers', apiLimiter, timersRouter);
apiRouter.use('/v1/alerts', apiLimiter, alertsRouter);
apiRouter.use('/v1/hub', apiLimiter, hubRouter);
apiRouter.post('/v1/users/:primary/create-subhome', apiLimiter, observeActivity('home.create'), requireAuth, async (req, res) => {
  if (!req.user?.accountId || req.params.primary !== req.user.accountId) return res.sendStatus(403);
  try {
    const created = await createSubHome(db, req.user.accountId, req.user.uid, req.body ?? {});
    res.status(created ? 201 : 200).json({ success: true, homeId: req.body.homeId });
  } catch (error) {
    if (error instanceof HomeError) return res.status(error.status).json({ success: false, error: error.message });
    throw error;
  }
});
apiRouter.use('/v1/users', apiLimiter, automationRecordsRouter, usersRouter);
apiRouter.use('/v1/backup', apiLimiter, backupRouter);
apiRouter.use('/v1/system', apiLimiter, systemRouter);
apiRouter.use('/v1/auth', authRouter);
apiRouter.use('/v1/auth', identityRouter);

// ==========================================
// TƯƠNG THÍCH NGƯỢC CHO GIAO DIỆN WEB CŨ (BACKWARD COMPATIBILITY)
// ==========================================
apiRouter.get('/node-server/state', requireAdminAuth, apiLimiter, (req: Request, res: Response) => {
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

  const ramMetrics = getRamMetrics();
  const cpuMetrics = getCpuMetrics();
  const diskMetrics = getDiskMetrics();
  const now = new Date();
  const uptimeSec = Math.floor(process.uptime());

  res.json({
    uptime: uptimeSec,
    uptimeFormatted: formatUptimeString(uptimeSec),
    serverTimestamp: now.getTime(),
    serverTimeIso: now.toISOString(),
    serverTimeFormatted: now.toLocaleString('vi-VN', { timeZone: 'Asia/Ho_Chi_Minh' }),
    cpu: cpuMetrics,
    ram: ramMetrics.system,
    disk: diskMetrics,
    memory: ramMetrics.process,
    subsystems: {
      mqtt: {
        connected: Boolean(mqttClient && mqttClient.connected),
        broker: 'HiveMQ Cloud TLS 8883',
        lastMessageAt: state.mqttStatus?.lastMessageAt || null,
        reconnectCount: state.mqttStatus?.reconnectCount || 0,
      },
      firestore: {
        connected: true,
        projectId: 'smarthome-98dd7',
        region: 'asia-southeast1',
      },
      cron: {
        active: true,
        timezone: 'Asia/Ho_Chi_Minh',
        lastRunAt: state.cronStatus?.lastRunAt || null,
      },
    },
    pendingTasksCount: Object.keys(sanitizedPendingTasks).length,
    pendingTasks: sanitizedPendingTasks,
    activeTimersCount: Object.keys(sanitizedActiveTimers).length,
    activeTimers: sanitizedActiveTimers,
    activeSchedulesCount: Object.keys(state.activeSchedules || {}).length,
    activeSchedules: state.activeSchedules,
  });
});

apiRouter.get('/node-server/logs', requireAdminAuth, apiLimiter, (req: Request, res: Response) => {
  res.json({ logs: serverLogs });
});

const ownerLoginLimit = rateLimit({
  windowMs: 5 * 60_000, limit: 8, skipSuccessfulRequests: true, standardHeaders: true, legacyHeaders: false,
  skip: req => req.body?.action !== 'verify_admin',
  message: { success: false, error: 'Đã vượt giới hạn đăng nhập. Vui lòng thử lại sau 5 phút.' },
});
apiRouter.post('/node-server/action', actionLimiter, observeActivity(legacyAction), ownerLoginLimit, requireAdminAuth, async (req: Request, res: Response) => {
  const { action, payload } = req.body;

  if (action === 'verify_admin' && req.authToken && safeCompare(req.authToken, ADMIN_SECRET)) {
    // A label supplied with a shared key is a declaration, never an authorization claim.
    const operator = displayLabel(req.body?.operatorName);
    if (operator && req.user) { req.user.displayName = operator; req.user.authMethod = 'declared'; }
    return res.set('Cache-Control', 'no-store').json({ success: true, token: signAdminSession(operator) });
  }
  if (action === 'verify_admin') {
    return res.status(403).json({ success: false, error: 'Cần mã quản trị của chủ hệ thống.' });
  }
  if (action === 'check_auth') {
    return res.json({ success: true, message: 'Xác thực Quản trị viên hợp lệ.' });
  }

  if (action === 'clean_junk') {
    cleanJunkAccounts();
    return res.json({ success: true, message: 'Đã kích hoạt tác vụ dọn dẹp tài khoản rác.' });
  }

  if (action === 'test_command') {
    const target = await authorizeDeviceRequest(req, payload?.topic, payload?.state);
    if (!target) return res.sendStatus(403);
    const topic = target.baseTopic;
    const stateVal = payload.state === true || payload.state === '1' ? '1' : '0';
    if (!await sendCommandWithRetry(topic, stateVal, 'web_admin_test')) return res.sendStatus(503);
    return res.json({ success: true, message: `Đã gửi lệnh điều khiển tới ${topic} -> ${stateVal}` });
  }

  if (action === 'clear_logs') {
    serverLogs.length = 0;
    addLog('[BACKEND]', 'Đã xóa trắng nhật ký màn hình.', 'info');
    return res.json({ success: true, message: 'Đã xóa nhật ký.' });
  }

  if (action === 'restart_server') {
    addLog('[BACKEND]', '⚠ Đã nhận lệnh Restart từ Web Admin. Đang tắt máy chủ...', 'warn');
    setTimeout(() => {
      process.exit(1);
    }, 1500);
    return res.json({ success: true, message: 'Đã gửi tín hiệu khởi động lại Server.' });
  }

  res.status(400).json({ error: 'Hành động không hợp lệ' });
});

apiRouter.post('/backup-server/proxy-ping', requireAdminAuth, actionLimiter, async (req: Request, res: Response) => {
  const { serverUrl } = req.body;
  if (!serverUrl || typeof serverUrl !== 'string') {
    return res.status(400).json({ connected: false, error: 'Thiếu serverUrl' });
  }
  try {
    const parsed = new URL(serverUrl);
    if (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') {
      return res.status(400).json({ connected: false, error: 'Giao thức serverUrl không hợp lệ (chỉ chấp nhận http hoặc https)' });
    }
    // A monitoring request is only delegated to the server for an operator-configured origin.
    const allowed = (process.env.MONITOR_ALLOWED_ORIGINS || '').split(',').map(v => v.trim()).filter(Boolean);
    if (parsed.protocol !== 'https:' || parsed.username || parsed.password || !allowed.includes(parsed.origin)) {
      return res.status(403).json({ connected: false, error: 'MONITOR_ORIGIN_NOT_ALLOWED' });
    }
    const target = serverUrl.replace(/\/+$/, '') + '/render-heartbeat';
    const controller = new AbortController();
    const timeout = setTimeout(() => controller.abort(), 4000);
    const testRes = await fetch(target, { signal: controller.signal, redirect: 'error' });
    clearTimeout(timeout);
    if (testRes.ok) {
      const text = await testRes.text();
      return res.json({ connected: true, heartbeatMessage: text });
    }
  } catch (e: any) {}
  return res.status(502).json({ connected: false, error: 'MONITOR_UNREACHABLE' });
});

apiRouter.get('/backup-server/status', apiLimiter, requireAdminAuth, (req: Request, res: Response) => {
  const ramMetrics = getRamMetrics();
  const cpuMetrics = getCpuMetrics();
  const diskMetrics = getDiskMetrics();
  const now = new Date();
  const uptimeSec = Math.floor(process.uptime());

  res.json({
    status: 'connected',
    serverName: 'ZenHome Node.js Background Server (Thời gian thực)',
    heartbeatMessage: 'Trạm giám sát IoT đang thức! (Đã Modular hóa & Bảo mật)',
    version: '2.5.0-stem',
    uptimeSeconds: uptimeSec,
    uptimeFormatted: formatUptimeString(uptimeSec),
    serverTimestamp: now.getTime(),
    serverTimeIso: now.toISOString(),
    serverTimeFormatted: now.toLocaleString('vi-VN', { timeZone: 'Asia/Ho_Chi_Minh' }),
    connectedDatabase: 'smarthome-98dd7',
    region: 'asia-southeast1',
    mqttBroker: 'mqtts://e164fa85145b4a4c8e56a723ef3187e1.s1.eu.hivemq.cloud:8883',
    cpu: cpuMetrics,
    ram: ramMetrics.system,
    disk: diskMetrics,
    memory: ramMetrics.process,
    subsystems: {
      mqtt: {
        connected: Boolean(mqttClient && mqttClient.connected),
        broker: 'HiveMQ Cloud TLS 8883',
        lastMessageAt: state.mqttStatus?.lastMessageAt || null,
        reconnectCount: state.mqttStatus?.reconnectCount || 0,
      },
      firestore: {
        connected: true,
        projectId: 'smarthome-98dd7',
        region: 'asia-southeast1',
      },
      cron: {
        active: true,
        timezone: 'Asia/Ho_Chi_Minh',
        lastRunAt: state.cronStatus?.lastRunAt || null,
      },
    },
    processInfo: {
      nodeVersion: process.version,
      platform: process.platform,
      pid: process.pid,
    },
    activeObservers: [
      { name: 'startListeningToDeleteRequests()', status: 'active', type: 'Firestore Cleanup Observer', description: 'Lắng nghe collection delete_requests.' },
      { name: 'startListeningToUnlinkRequests()', status: 'active', type: 'Account Unlink Observer', description: 'Giải phóng email/phone cho người dùng.' },
      { name: 'startListeningToAlerts()', status: 'active', type: 'Security & Auto Cleanup Observer', description: 'Bắt sự kiện removed của user.' },
      { name: 'startJunkAccountCleanupCron()', status: 'active', type: 'Daily Garbage Collector (03:00)', description: 'Quét tài khoản rác.' },
      { name: 'sendCommandWithRetry()', status: 'active', type: 'MQTT Resiliency Worker', description: 'Thử lại kết nối ESP32.' }
    ],
    lastHeartbeat: new Date().toISOString(),
  });
});

apiRouter.post('/backup-server/delete-request', observeActivity('access.deleteRequest'), requireAdminAuth, actionLimiter, async (req: Request, res: Response) => {
  const { targetUser, targetUid, macAddress } = req.body;
  if (!targetUser) {
    return res.status(400).json({ success: false, error: 'Thiếu thông tin targetUser' });
  }
  const transactionId = `DEL-${Date.now()}-${Math.random().toString(36).substring(2, 6).toUpperCase()}`;
  if (!await executeDeleteAccountRequest(targetUser, targetUid)) return res.sendStatus(409);
  invalidateDashboardCache();
  res.json({
    success: true,
    transactionId,
    targetUser,
    macAddress: macAddress || 'ESP32_MAC',
    status: 'PROCESSED_BY_ZENHOME_SERVER',
    message: `Server ZenHome đã tiếp nhận lệnh xóa tài khoản ${targetUser}.`,
    timestamp: new Date().toISOString(),
  });
});

apiRouter.post('/backup-server/trigger-backup', observeActivity('backup.create'), requireAdminAuth, actionLimiter, async (req: Request, res: Response) => {
  try {
    const record = await createRealDatabaseBackup();
    res.json({
      success: true,
      backup: record,
      message: 'Tạo bản sao lưu dữ liệu Firestore thực tế thành công trên Server (Đã lưu vào Disk)!',
    });
  } catch {
    res.status(503).json({ success: false, error: 'Không tạo được bản sao lưu đầy đủ. Hãy kiểm tra Firestore và ổ đĩa.' });
  }
});

apiRouter.get('/backup-server/backups', requireAdminAuth, apiLimiter, (req: Request, res: Response) => {
  res.json({ backups: storedBackups });
});

apiRouter.use('/backup-server', backupTransfers);
