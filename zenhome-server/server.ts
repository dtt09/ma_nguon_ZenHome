import 'dotenv/config';
import { stepUp } from './server/middlewares/adminStepUp';
import { adminActivity, commandAction, deploymentJournal, intrusion } from './server/middlewares/adminActivity';
import { describeActor } from './server/core/activityContext';
import express, { Request, Response } from 'express';
import cors from 'cors';
import path from 'path';
import fs from 'fs';
import { fileURLToPath } from 'url';
import { createServer } from 'http';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
import { Server } from 'socket.io';
import { serverLogs, logListeners, addLog, state, systemAlertListeners } from './server/zenhomeState';
import { initZenHomeWorker, sendCommandWithRetry } from './server/zenhomeWorker';
import { apiRouter } from './server/routes/api';
import { mountWebAdmin } from './server/core/webAdminRoutes';
import { syncServerConfigToFirestore, startNetworkSyncWatcher } from './server/core/networkSync';
import { client as mqttClient } from './server/core/mqtt';
import { authenticateCredential, requireAdminAuth } from './server/middlewares/auth';
import { apiLimiter, actionLimiter } from './server/middlewares/rateLimiter';
import { isTokenRevoked } from './server/core/passkeyService';
import { authorizeDeviceRequest } from './server/core/deviceAuthorization';


const serverStartTime = new Date();

const app = express();
const PORT = process.env.PORT ? parseInt(process.env.PORT, 10) : 5000;

// ==========================================
// BẢO MẬT HỆ THỐNG: SECURITY HEADERS & HARDENING
// ==========================================
app.disable('x-powered-by');
app.use((req, res, next) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('Referrer-Policy', 'strict-origin-when-cross-origin');
  res.setHeader('Permissions-Policy', 'camera=(), microphone=(), geolocation=()');
  if (req.secure || req.headers['x-forwarded-proto'] === 'https') {
    res.setHeader('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
  }
  next();
});

app.set('trust proxy', process.env.TRUST_PROXY === '1' ? 1 : false);
app.use(intrusion.traps);

// Enable CORS with strict whitelist (ZH-HIGH-12: Loại bỏ hoàn toàn origin: '*')
const defaultAllowedOrigins = [
  'http://localhost:3000',
  'http://127.0.0.1:3000',
  'http://localhost:5000',
  'http://127.0.0.1:5000',
  'http://localhost:5173',
  'http://127.0.0.1:5173',
  'https://zenhome.local',
];

const envOrigins = (process.env.ALLOWED_ORIGINS || process.env.CORS_ORIGIN || '')
  .split(',')
  .map(o => o.trim())
  .filter(o => o && o !== '*');

const localOrigins = ['http://127.0.0.1:' + PORT, 'http://localhost:' + PORT];
const allowedOrigins = Array.from(new Set([
  ...(process.env.NODE_ENV === 'production' ? localOrigins : [...defaultAllowedOrigins, ...localOrigins]), ...envOrigins,
]));

const corsOriginValidator = (origin: string | undefined, callback: (err: Error | null, allow?: boolean) => void) => {
  // Cho phép Mobile Apps (Flutter) hoặc Server-to-Server requests không gửi header Origin
  if (!origin) {
    return callback(null, true);
  }
  if (allowedOrigins.includes(origin)) {
    return callback(null, true);
  }
  return callback(null, false);
};

app.use((req, res, next) => {
  const origin = req.get('origin');
  if (origin && !allowedOrigins.includes(origin)) { res.sendStatus(403); return; }
  next();
});
app.use(cors({
  origin: corsOriginValidator,
  credentials: true,
  methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization', 'x-api-key', 'X-ZenHome-Client', 'X-ZenHome-Approval'],
}));

// Tạo HTTP server và Socket.io instance với CORS bảo mật
const httpServer = createServer(app);
const io = new Server(httpServer, {
  cors: {
    origin: (origin, callback) => {
      if (!origin || allowedOrigins.includes(origin)) {
        return callback(null, true);
      }
      return callback(new Error(`WebSocket CORS policy violation: Origin '${origin}' is not allowed.`));
    },
    credentials: true,
  }
});

// Keep the global parser small; upload/import routes must opt into their own limits.
app.post('/api/v1/hub/ota/upload', actionLimiter, requireAdminAuth, express.json({ limit: '6mb' }));
app.use(express.json({ limit: process.env.JSON_BODY_LIMIT?.trim() || '256kb' }));

// Start ZenHome Node.js Background Worker (MQTT, Firebase, Cronjobs, Backup Observers)
initZenHomeWorker();

// API Routes
app.use('/api', apiRouter);

// Endpoint giữ nhịp tim cơ bản (Health check)
app.get('/render-heartbeat', (req: Request, res: Response) => {
  res.send('Trạm giám sát IoT & Server Backup ZenHome đang thức! (Độc lập & Bảo mật)');
});

// ==========================================
// PHỤC VỤ TÀI NGUYÊN TĨNH & FILE DOWNLOADS (APK OTA)
// ==========================================
const publicPath = path.resolve(__dirname, 'public');
if (!fs.existsSync(publicPath)) {
  fs.mkdirSync(publicPath, { recursive: true });
}
const downloadsPath = path.join(publicPath, 'downloads');
if (!fs.existsSync(downloadsPath)) {
  fs.mkdirSync(downloadsPath, { recursive: true });
}
// Tự động log và phục vụ APK với đầy đủ header (Content-Disposition, Accept-Ranges, Content-Type)
app.get(['/public/downloads/:filename', '/downloads/:filename'], apiLimiter, (req: Request, res: Response, next) => {
  // ZH-CRIT-08 / Path Traversal Protection: Sanitize filename using path.basename
  const filename = path.basename(String(req.params.filename));
  console.log(`[DOWNLOAD] 📥 Nhận yêu cầu tải file APK (${filename}) từ IP: ${req.ip || req.socket.remoteAddress} (User-Agent: ${req.get('user-agent')})`);
  const targetFile = path.resolve(downloadsPath, filename);
  if (targetFile.startsWith(downloadsPath) && fs.existsSync(targetFile)) {
    res.setHeader('Content-Type', 'application/vnd.android.package-archive');
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Accept-Ranges', 'bytes');
    return res.sendFile(targetFile);
  }
  next();
});

// Phục vụ Firmware OTA cho ESP32 với bảo vệ chống Path Traversal
const firmwareDir = path.join(publicPath, 'firmware', 'esp32');
if (!fs.existsSync(firmwareDir)) {
  fs.mkdirSync(firmwareDir, { recursive: true });
}
app.get(['/public/firmware/esp32/:filename', '/firmware/esp32/:filename'], apiLimiter, (req: Request, res: Response, next) => {
  const filename = path.basename(String(req.params.filename));
  console.log(`[OTA-DOWNLOAD] 📦 ESP32 đang tải file firmware (${filename}) từ IP: ${req.ip || req.socket.remoteAddress}`);
  const targetFile = path.join(firmwareDir, filename);
  if (fs.existsSync(targetFile)) {
    res.setHeader('Content-Type', 'application/octet-stream');
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Accept-Ranges', 'bytes');
    return res.sendFile(targetFile);
  }
  next();
});

app.use('/public', express.static(publicPath));

// ==========================================
// PHỤC VỤ WEBSITE REACT ADMIN TĨNH (SPA FULL-STACK)
// ==========================================
const webDistPath = path.resolve(__dirname, '../zenhome-web/dist');

if (fs.existsSync(webDistPath)) {
  mountWebAdmin(app, webDistPath);
} else {
  // Nếu chưa có bản build của web, chuyển hướng về Swagger API Docs
  app.get('/', (req: Request, res: Response) => {
    res.redirect('/api/docs');
  });
}

import { getCpuMetrics, getRamMetrics, getDiskMetrics, formatUptimeString } from './server/core/systemTelemetry';

// ==========================================
// TRÌNH THU THẬP TELEMETRY THỜI GIAN THỰC (Bi-directional Telemetry Engine)
// ==========================================
export function getServerTelemetry() {
  const now = new Date();
  const uptimeSec = Math.floor(process.uptime());
  const cpu = getCpuMetrics();
  const ram = getRamMetrics();
  const disk = getDiskMetrics();

  return {
    serverTimestamp: now.getTime(),
    serverTimeIso: now.toISOString(),
    serverTimeFormatted: now.toLocaleString('vi-VN', { timeZone: 'Asia/Ho_Chi_Minh' }),
    bootTime: serverStartTime.toISOString(),
    uptime: uptimeSec,
    uptimeFormatted: formatUptimeString(uptimeSec),
    cpu,
    ram: ram.system,
    disk,
    memory: ram.process,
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
      arch: process.arch,
      pid: process.pid,
    },
    pendingTasksCount: Object.keys(state.pendingTasks || {}).length,
    activeTimersCount: Object.keys(state.activeTimers || {}).length,
    activeSchedulesCount: Object.keys(state.activeSchedules || {}).length,
    latestIndoorTemp: state.latestIndoorTemp,
    espOnlineStatus: state.espOnlineStatus,
    connectedClients: io.engine.clientsCount,
  };
}

// ==========================================
// THỰC THI WEBSOCKETS (Real-time Logs & Bi-directional Telemetry)
// Bắt buộc xác thực Socket.io Handshake chống rò rỉ Logs và bắn lệnh trái phép (SEC-03)
// ==========================================
io.use(async (socket, next) => {
  const supplied = socket.handshake.auth?.token || socket.handshake.headers['x-api-key'] ||
    /^Bearer (\S+)$/i.exec(socket.handshake.headers.authorization || '')?.[1];
  if (typeof supplied !== 'string') return next(new Error('Unauthorized'));
  const token = supplied.trim();
  const user = await authenticateCredential(token);
  if (!user || user.role === 'admin' &&
      (intrusion.restricted(token) || !stepUp.validForRead(token, user.authenticatedAt))) return next(new Error('Unauthorized'));
  socket.data.user = user;
  socket.data.authToken = token;
  next();
});

io.on('connection', (socket) => {
  const expired = () => isTokenRevoked(socket.data.authToken) || Date.now() >= (socket.data.user.expiresAt ?? Infinity)
    || (socket.data.user.role === 'admin' && (intrusion.restricted(socket.data.authToken) ||
      !stepUp.validForRead(socket.data.authToken, socket.data.user.authenticatedAt)));
  socket.use((_packet, next) => {
    if (expired()) { socket.disconnect(true); return; }
    next();
  });
  const sessionCheck = setInterval(() => { if (expired()) socket.disconnect(true); }, 1000);
  socket.once('disconnect', () => clearInterval(sessionCheck));
  const isAdmin = socket.data.user && socket.data.user.role === 'admin';

  // PHÂN QUYỀN WEBSOCKET NÂNG CAO (SEC-SOCKET-01):
  // Chỉ tài khoản Quản trị viên (Admin) mới được tham gia admin_room để nhận Logs và Telemetry
  if (isAdmin) {
    socket.join('admin_room');

    // Gửi lô log ban đầu cho admin vừa kết nối (tối đa 300 dòng)
    socket.emit('init_logs', serverLogs.slice(-300));

    // Gửi telemetry ban đầu ngay khi kết nối
    socket.emit('telemetry_update', getServerTelemetry());

    // Admin yêu cầu tải lại logs bất cứ lúc nào
    socket.on('request_logs', () => {
      socket.emit('init_logs', serverLogs.slice(-300));
    });

    // Admin yêu cầu đồng bộ telemetry tức thì
    socket.on('request_telemetry', () => {
      socket.emit('telemetry_update', getServerTelemetry());
    });
  }

  // Client gửi ping để đo độ trễ hai chiều (Round-Trip Latency / RTT Ping-Pong)
  socket.on('client_ping', (data: any, ack?: (res: any) => void) => {
    const telemetry = isAdmin ? getServerTelemetry() : { timestamp: Date.now() };
    const pongData = {
      ...telemetry,
      clientTimestamp: data?.clientTimestamp || Date.now(),
      serverAckTime: Date.now(),
    };
    if (typeof ack === 'function') {
      ack(pongData);
    } else {
      socket.emit('server_pong', pongData);
    }
  });

  // Client gửi lệnh điều khiển thiết bị qua WebSocket siêu tốc (Kiểm tra quyền sở hữu topic)
  socket.on('device_cmd', async (data) => {
    if (!data) return;
    const started = performance.now();
    let status: number | null = null;
    try {
      if (isAdmin) {
        // Administrative commands must use the HTTP endpoint with a one-use approval.
        status = 403;
        socket.emit('command_error', { error: 'ADMIN_CONFIRMATION_REQUIRED' });
        return;
      }
      const target = await authorizeDeviceRequest({ user: socket.data.user }, data.topic, data.state);
      if (!target || expired()) { status = 403; return; }
      if (!socket.connected) return;
      const queued = await sendCommandWithRetry(target.baseTopic, data.state === true || data.state === '1' ? '1' : '0', 'web_socket');
      status = queued ? 202 : 503;
      if (!queued) socket.emit('command_error', { error: 'DEVICE_UNAVAILABLE' });
    } catch {
      status = 503;
      socket.emit('command_error', { error: 'DEVICE_UNAVAILABLE' });
    } finally {
      void adminActivity.record({
        action: commandAction(data.state), recordedAt: Date.now(), status, durationMs: Math.round(performance.now() - started),
        actor: describeActor(socket.data.user, socket.handshake.headers['user-agent'], 'Socket.IO'),
      });
    }
  });

  socket.on('disconnect', () => {
    // Tự động dọn dẹp khi ngắt kết nối
  });
});

// Broadcast log mới theo thời gian thực (CHỈ gửi cho các client trong admin_room)
const broadcastNewLog = (entry: any) => {
  io.to('admin_room').emit('new_log', entry);
};
logListeners.add(broadcastNewLog);

// Broadcast system alert mới theo thời gian thực (CHỈ gửi cho các client trong admin_room)
const broadcastNewAlert = (alert: any) => {
  io.to('admin_room').emit('system_alert', alert);
};
systemAlertListeners.add(broadcastNewAlert);

// Broadcast telemetry định kỳ CHỈ KHI có client đang kết nối trong admin_room (Demand-Driven Telemetry)
// Tiết kiệm 100% CPU/RAM thu thập telemetry khi không có người theo dõi dashboard
setInterval(() => {
  const adminRoom = io.sockets.adapter.rooms.get('admin_room');
  if (adminRoom && adminRoom.size > 0) {
    io.to('admin_room').emit('telemetry_update', getServerTelemetry());
  }
}, 3000);

// Khởi chạy server thống nhất (Full-Stack Unified)
httpServer.listen(PORT, process.env.BIND_HOST?.trim() || '0.0.0.0', async () => {
  void deploymentJournal.start();
  // 1. Tự động nhận diện IPv4 máy chủ và đồng bộ lên Database Cloud Firestore
  const netConfig = await syncServerConfigToFirestore(PORT);
  
  // 2. Khởi chạy bộ lắng nghe thay đổi IP mạng (30s/lần)
  if (process.env.PUBLIC_SERVER_URL?.trim()) startNetworkSyncWatcher(PORT, 30000);

  console.log(`========================================================`);
  console.log(`🚀 ZenHome Full-Stack Unified System running at:`);
  console.log(`   ➜ Local Access:     http://localhost:${PORT}`);
  console.log(`   ➜ LAN Web/Admin:    http://${netConfig.localIp}:${PORT}`);
  console.log(`   ➜ Direct APK (OTA): ${netConfig.directApkUrl}`);
  console.log(`   ➜ Interactive Docs: http://${netConfig.localIp}:${PORT}/api/docs`);
  console.log(`   ➜ RESTful API Base: http://${netConfig.localIp}:${PORT}/api/v1`);
  console.log(`   ➜ WebSockets:       Port ${PORT} (Socket.io Ready)`);
  console.log(`========================================================`);
  addLog('[BACKEND]', `✅ Server ZenHome (IP: ${netConfig.localIp}:${PORT}) đã khởi chạy & đồng bộ Database thành công!`, 'success');
});
