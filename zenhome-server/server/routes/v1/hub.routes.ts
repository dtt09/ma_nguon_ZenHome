import { observeActivity } from '../../middlewares/adminActivity';
import { isHomeId, macVariants, issueEnrollmentTicket, verifyHubEnrollment } from '../../core/hubEnrollment';
import { hubTelemetryKey, matchesHubBinding } from '../../core/hubIdentity';
import { sendHubCommand } from '../../core/hubCommand';
import { validatePin } from '../../middlewares/validation';
import { revokeHubBinding } from '../../core/hubBinding';
import { signFirmwareBinary, getFirmwarePrivateKeyPem } from '../../core/firmwareSigner';
import { generateHubClientCert, verifyHubClientCertificate, getOrCreateRootCa } from '../../core/clientCertManager';
import { Router, Request, Response } from 'express';
import fs from 'fs';
import path from 'path';
import crypto from 'crypto';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

import { addLog, state } from '../../zenhomeState';
import { findUser } from '../../utils/firestoreHelper';
import { client } from '../../core/mqtt';
import { requireAuth, requireAdminAuth, checkUserPermission, checkOwnerOrAdminPermission, safeCompare, authenticateToken } from '../../middlewares/auth';
import { actionLimiter } from '../../middlewares/rateLimiter';
import { hasMemberDeviceAccess, allowsHomeTopic, normalizeMacAddress } from '../../core/deviceAuthorization';
import { getCurrentServerConfig } from '../../core/networkSync';
import { db, FieldValue } from '../../core/firebase';

function physicalMac(value: unknown): string | null {
  return normalizeMacAddress(value);
}

function allowedFirmwareUrl(value: unknown): boolean {
  if (typeof value !== 'string') return false;
  try {
    const url = new URL(value);
    if (url.protocol !== 'https:' || url.username || url.password || url.search || url.hash) return false;
    if (url.origin === 'https://github.com') return /^\/dtt09\/ma_nguon_ZenHome\/releases\/(latest\/download|download\/[\w.-]+)\/[\w.-]+\.bin$/.test(url.pathname);
    return url.origin === process.env.PUBLIC_SERVER_URL?.replace(/\/$/, '') && url.pathname === '/public/firmware/esp32/firmware.bin';
  } catch { return false; }
}

export const hubRouter = Router();

/**
 * @route   GET /api/v1/hub/ota/info
 * @desc    Lấy thông tin file binary firmware ESP32 hiện có trên Web Server (Công khai cho App & Thiết bị)
 */
hubRouter.get('/ota/info', async (req: Request, res: Response) => {
  try {
    const config = getCurrentServerConfig();
    const firmwareDir = path.resolve(__dirname, '../../../public/firmware/esp32');
    const firmwareFile = path.join(firmwareDir, 'firmware.bin');

    let exists = fs.existsSync(firmwareFile);
    let size = 0;
    let sha256 = '';
    let updatedAt = '';

    if (exists) {
      const stat = fs.statSync(firmwareFile);
      size = stat.size;
      updatedAt = stat.mtime.toISOString();
      const fileBuf = fs.readFileSync(firmwareFile);
      sha256 = crypto.createHash('sha256').update(fileBuf).digest('hex').toUpperCase();
    }

    let firestoreMeta: any = null;
    if (db) {
      try {
        const snap = await db.collection('system_config').doc('esp32_firmware').get();
        if (snap.exists) firestoreMeta = snap.data();
      } catch (e: any) {
        console.warn('[OTA] Không thể đọc Firestore esp32_firmware:', e.message);
      }
    }

    const directUrl = firestoreMeta?.directUrl;
    const matches = Boolean(firestoreMeta && allowedFirmwareUrl(directUrl) && /^[0-9a-f]{64}$/i.test(firestoreMeta.sha256) &&
      typeof firestoreMeta.signatureHex === 'string' && /^(?:[a-f\d]{2}){1,144}$/i.test(firestoreMeta.signatureHex) &&
      (!exists || (sha256 === firestoreMeta.sha256.toUpperCase() && size === Number(firestoreMeta.fileSizeBytes))));
    res.json({ success: true, data: {
      exists: matches, version: matches ? firestoreMeta.version : null, buildNumber: matches ? firestoreMeta.buildNumber : null,
      fileName: 'firmware.bin', fileSizeBytes: matches ? firestoreMeta.fileSizeBytes : 0,
      sha256: matches ? firestoreMeta.sha256 : null, signatureHex: matches ? firestoreMeta.signatureHex : null,
      directUrl: matches ? directUrl : null, releaseNotesVi: matches ? firestoreMeta.releaseNotesVi || '' : '',
      lastDeployedAt: matches ? firestoreMeta.lastDeployedAt || updatedAt : null,
      supportedHardware: 'ESP32 (min_spiffs.csv dual OTA)',
    } });

  } catch (err: any) {
    res.status(500).json({ success: false, error: err.message });
  }
});

/**
 * @route   GET /api/v1/hub/verify-binding
 * @desc    Xác thực đồng nhất User & MAC giữa phần cứng ESP32 và cơ sở dữ liệu Firestore
 *          (Công khai cho vi điều khiển ESP32 gọi khi boot / kết nối Wi-Fi)
 */
hubRouter.get('/verify-binding', (_req, res) => {
  res.set('Allow', 'POST').status(405).json({ success: false, valid: false });
});

hubRouter.post('/enrollment', observeActivity('device.enroll'), actionLimiter, requireAuth, async (req, res) => {
  const homeId = req.body?.userId;
  if (typeof homeId !== 'string' || !isHomeId(homeId)) return res.sendStatus(400);
  const ownerUid = req.user?.uid;
  if (!ownerUid) return res.sendStatus(403);
  const bindingToken = crypto.randomBytes(32).toString('base64url');
  const digest = crypto.createHash('sha256').update(bindingToken).digest('hex');
  const status = await issueEnrollmentTicket(db, homeId, ownerUid, digest);
  if (status !== 200) return res.sendStatus(status);
  res.set('Cache-Control', 'no-store').json({ success: true, bindingToken });
});

hubRouter.post('/verify-binding', actionLimiter, async (req, res) => {
  const homeId = req.body?.userId;
  const mac = physicalMac(req.body?.macAddress);
  const token = /^Bearer ([A-Za-z0-9_-]{43})$/.exec(req.get('Authorization') || '')?.[1];
  if (!token || typeof homeId !== 'string' || !isHomeId(homeId) || !mac) {
    return res.status(403).json({ success: false, valid: false });
  }
  const digest = crypto.createHash('sha256').update(token).digest('hex');
  try {
    const valid = await verifyHubEnrollment(db, homeId, mac, digest);
    return res.status(valid ? 200 : 403).json({ success: valid, valid });
  } catch {
    return res.status(503).json({ success: false, valid: false });
  }
});

hubRouter.use(requireAuth);

/**
 * @route   POST /api/v1/hub/notify-reset
 * @desc    Tiếp nhận thông báo ESP32 đã boot lại / Factory Reset về trạng thái chưa liên kết để tự động hủy liên kết trên Firestore & App
 *          YÊU CẦU XÁC THỰC: Chỉ Chủ sở hữu tài khoản (Owner) hoặc Quản trị viên (Admin) mới có quyền hủy liên kết!
 */
hubRouter.post('/notify-reset', observeActivity('device.notifyReset'), async (req: Request, res: Response) => {
  try {
    const cleanMac = physicalMac(req.body?.macAddress);
    if (!cleanMac) return res.sendStatus(400);
    const homes = await db.collection('users').where('macAddress', 'in', macVariants(cleanMac)).get();
    let unlinkedCount = 0;
    for (const doc of homes.docs) {
      const data = doc.data();
      if (!checkOwnerOrAdminPermission(req, { id: doc.id, data })) continue;
      if (await revokeHubBinding(db, doc.id, data, true)) {
        unlinkedCount++;
        addLog('[RESET-NOTIFY]', `Đã hủy liên kết Hub [${cleanMac}] khỏi nhà [${doc.id}].`, 'warn');
      }
    }

    res.json({
      success: true,
      message: `Đã xử lý thông báo boot lại / reset của Hub [${cleanMac}]. Hủy liên kết ${unlinkedCount} tài khoản.`,
      unlinkedCount,
      macAddress: cleanMac,
      timestamp: new Date().toISOString(),
    });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

/**
 * @route   GET /api/v1/hub/status
 * @desc    Lấy trạng thái kết nối THỰC TẾ của Hub ESP32 trung tâm (dựa trên DB và MQTT heartbeat)
 */
hubRouter.get('/status', async (req: Request, res: Response) => {
  try {
    const userIdQuery = (req.query.userId as string | undefined) || (req.user?.role === 'user' ? req.user.accountId : undefined);
    const user = await findUser(userIdQuery);

    if (!user) {
      return res.status(404).json({ success: false, error: 'Không tìm thấy người dùng trong cơ sở dữ liệu.' });
    }

    if (!checkUserPermission(req, user)) {
      return res.status(403).json({ success: false, error: 'Forbidden: Bạn không có quyền truy cập trạng thái Hub của tài khoản này.' });
    }

    const mac = user.data.macAddress;
    const configuredDevices: any[] = (Array.isArray(user.data.devices) ? user.data.devices : []).filter((d: any) => d && hasMemberDeviceAccess(req, user, d.id));
    const activeSchedulesCount = Object.values(state.activeSchedules).filter(s => allowsHomeTopic(req, user, s.baseTopic)).length;
    const activeTimersCount = Object.keys(state.activeTimers).filter(t => allowsHomeTopic(req, user, t.replace(/_(on|off)$/, ''))).length;

    if (!mac || mac.trim() === '') {
      return res.json({
        success: true,
        hub: {
          userId: user.id,
          macAddress: null,
          connectionStatus: 'UNLINKED',
          message: 'Tài khoản chưa được liên kết với phần cứng ESP32 nào trong cơ sở dữ liệu.',
          totalConfiguredDevices: configuredDevices.length,
          activeSchedulesCount,
          activeTimersCount,
        },
        timestamp: new Date().toISOString(),
      });
    }

    const telemetryKey = hubTelemetryKey(user.id, user.data);
    const onlineInfo = telemetryKey ? state.espOnlineStatus[telemetryKey] : null;
    const isOnline = Boolean(onlineInfo && onlineInfo.isOnline);
    const tempObj = telemetryKey ? state.latestIndoorTemp[telemetryKey] : null;

    res.json({
      success: true,
      hub: {
        userId: user.id,
        macAddress: mac,
        connectionStatus: isOnline ? 'ONLINE' : 'OFFLINE',
        lastSeen: onlineInfo?.lastSeen || null,
        indoorTemperatureCelsius: tempObj ? tempObj.temp : null,
        lastTelemetryTime: tempObj ? tempObj.updatedAt : null,
        totalConfiguredDevices: configuredDevices.length,
        configuredDevices: configuredDevices.map(d => ({
          id: d.id,
          name: d.name,
          room: d.room,
          ...(req.user?.role === 'admin' ? { pin: d.pin } : {}),
        })),
        activeSchedulesCount,
        activeTimersCount,
        mqttBroker: 'ZenHome Secure IoT Gateway (TLS)',
        message: isOnline
          ? 'Hub ESP32 đang trực tuyến và giao tiếp ổn định qua kênh MQTT.'
          : 'Hub ESP32 đang ngoại tuyến (có thể đang mất điện hoặc mất kết nối Wi-Fi).',
      },
      timestamp: new Date().toISOString(),
    });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

/**
 * @route   POST /api/v1/hub/link
 * @desc    Liên kết địa chỉ MAC của phần cứng ESP32 vào tài khoản người dùng trong Firestore
 */
hubRouter.post('/link', observeActivity('device.link'), (_req, res) => {
  res.status(409).json({ success: false, error: 'HUB_ENROLLMENT_REQUIRED' });
});

/**
 * @route   POST /api/v1/hub/unlink
 * @desc    Hủy liên kết Hub ESP32 khỏi tài khoản trong Firestore
 */
hubRouter.post('/unlink', observeActivity('device.unlink'), async (req: Request, res: Response) => {
  try {
    const { userId } = req.body;
    const targetUserId = userId || (req.user?.role === 'user' ? req.user.accountId : undefined);

    const user = await findUser(targetUserId);
    if (!user) {
      return res.status(404).json({ success: false, error: 'Không tìm thấy người dùng trong cơ sở dữ liệu.' });
    }

    if (!checkOwnerOrAdminPermission(req, user)) {
      return res.status(403).json({ success: false, error: 'Forbidden: Chỉ Chủ nhà hoặc Quản trị viên mới có quyền hủy liên kết phần cứng của tài khoản này.' });
    }

    const oldMac = user.data.macAddress;
    const expectedMac = req.body?.macAddress;
    if (expectedMac !== undefined && (!physicalMac(expectedMac) || physicalMac(expectedMac) !== physicalMac(oldMac))) {
      return res.status(409).json({ success: false, error: 'HUB_BINDING_CHANGED' });
    }
    if (!await revokeHubBinding(db, user.id, user.data)) {
      return res.status(409).json({ success: false, error: 'HUB_BINDING_CHANGED' });
    }

    addLog('[BACKEND]', `Đã hủy liên kết MAC [${oldMac}] khỏi tài khoản [${user.id}] trong Firestore`, 'warn');

    res.json({
      success: true,
      message: `Đã hủy liên kết Hub ESP32 khỏi tài khoản '${user.id}' thành công!`,
      timestamp: new Date().toISOString(),
    });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

/**
 * @route   POST /api/v1/hub/reset
 * @desc    Gửi lệnh Factory Reset từ xa tới thiết bị ESP32 thực tế qua kênh MQTT bảo mật
 */
hubRouter.post('/reset', observeActivity('device.reset'), async (req: Request, res: Response) => {
  try {
    const { userId } = req.body;
    const targetUserId = userId || (req.user?.role === 'user' ? req.user.accountId : undefined);

    const user = await findUser(targetUserId);
    if (!user) {
      return res.status(404).json({ success: false, error: 'Không tìm thấy người dùng trong cơ sở dữ liệu.' });
    }

    if (!checkOwnerOrAdminPermission(req, user)) {
      return res.status(403).json({ success: false, error: 'Forbidden: Chỉ Chủ nhà hoặc Quản trị viên mới có quyền gửi lệnh Factory Reset tới phần cứng của tài khoản này.' });
    }

    const mac = user.data.macAddress;
    if (!mac || mac.trim() === '') {
      return res.status(400).json({
        success: false,
        error: `Tài khoản '${user.id}' chưa liên kết với Hub ESP32 nào để có thể gửi lệnh Reset.`,
      });
    }

    if (req.body?.macAddress !== undefined && physicalMac(req.body.macAddress) !== physicalMac(mac)) {
      return res.status(409).json({ success: false, error: 'HUB_BINDING_CHANGED' });
    }
    const sent = await sendHubCommand(user.id, 'reset', { action: 'factory_reset' }, user.data);
    res.status(sent ? 202 : 503).json({ success: sent });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

/**
 * @route   POST /api/v1/hub/config
 * @desc    Đẩy cấu hình ánh xạ chân linh hoạt (Dynamic Pin Mapping) xuống LittleFS của ESP32
 */
hubRouter.post('/config', observeActivity('device.configure'), async (req: Request, res: Response) => {
  try {
    const { userId, devices } = req.body;

    if (!devices || !Array.isArray(devices)) {
      return res.status(400).json({ success: false, error: "Trường 'devices' phải là mảng cấu hình thiết bị [{ id, pin }]" });
    }

    const targetUserId = userId || (req.user?.role === 'user' ? req.user.accountId : undefined);
    const user = await findUser(targetUserId);
    if (!user) {
      return res.status(404).json({ success: false, error: 'Không tìm thấy người dùng trong cơ sở dữ liệu.' });
    }

    if (!checkOwnerOrAdminPermission(req, user)) {
      return res.status(403).json({ success: false, error: 'Forbidden: Chỉ Chủ nhà hoặc Quản trị viên mới có quyền nạp cấu hình phần cứng cho tài khoản này.' });
    }

    const mac = user.data.macAddress;
    if (!mac || mac.trim() === '') {
      return res.status(400).json({
        success: false,
        error: `Tài khoản '${user.id}' chưa liên kết với Hub ESP32 nào để nạp cấu hình phần cứng.`,
      });
    }

    const pins = new Set<number>();
    const ids = new Set<string>();
    if (devices.length > 16 || !devices.every(d => {
      if (!d || typeof d.id !== 'string' || !/^[A-Za-z0-9_-]{1,96}$/.test(d.id) || !Number.isInteger(d.pin) ||
        !validatePin(d.pin).valid || ids.has(d.id) || pins.has(d.pin) ||
        (d.room !== undefined && (typeof d.room !== 'string' || !/^[A-Za-z0-9_-]{1,96}$/.test(d.room)))) return false;
      pins.add(d.pin); ids.add(d.id);
      return true;
    })) return res.sendStatus(400);
    const sent = await sendHubCommand(user.id, 'config', { devices: devices.map(d => ({ id: d.id, pin: d.pin, room: d.room })) }, user.data);
    return res.status(sent ? 202 : 503).json({ success: sent });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

/**
 * @route   POST /api/v1/hub/ota/trigger
 * @desc    Phát lệnh qua MQTT yêu cầu Hub ESP32 tải firmware từ Web Server và nâng cấp OTA
 */
hubRouter.post('/ota/trigger', observeActivity('device.ota'), async (req: Request, res: Response) => {
  try {
    const { userId, macAddress, version } = req.body;
    const config = getCurrentServerConfig();
    const firmwareDir = path.resolve(__dirname, '../../../public/firmware/esp32');
    const firmwareFile = path.join(firmwareDir, 'firmware.bin');

    if (!fs.existsSync(firmwareFile)) {
      return res.status(404).json({
        success: false,
        error: 'Chưa có file firmware.bin trên máy chủ. Vui lòng tải lên firmware trước!',
      });
    }

    const stat = fs.statSync(firmwareFile);
    const fileBuf = fs.readFileSync(firmwareFile);
    const sha256 = crypto.createHash('sha256').update(fileBuf).digest('hex').toUpperCase();

    const targetUserId = userId || (req.user?.role === 'user' ? req.user.accountId : undefined);
    const user = await findUser(targetUserId);

    if (!user) {
      return res.status(404).json({ success: false, error: 'Không tìm thấy người dùng trong cơ sở dữ liệu.' });
    }

    if (!checkOwnerOrAdminPermission(req, user)) {
      return res.status(403).json({ success: false, error: 'Forbidden: Chỉ Chủ nhà hoặc Quản trị viên mới có quyền kích hoạt OTA cho tài khoản này.' });
    }

    const storedMac = (user.data.macAddress || '').trim();
    const targetMac = macAddress || storedMac;
    if (!storedMac || !targetMac || targetMac.trim() === '') {
      return res.status(400).json({ success: false, error: 'Hub chưa liên kết địa chỉ MAC để gửi lệnh OTA!' });
    }

    const cleanMac = targetMac.replace(/[:\-]/g, '').toUpperCase();
    const cleanStoredMac = storedMac.replace(/[:\-]/g, '').toUpperCase();
    if (cleanMac !== cleanStoredMac) {
      return res.status(403).json({ success: false, error: 'MAC của Hub không khớp thiết bị đã đăng ký.' });
    }
    const meta = (await db.collection('system_config').doc('esp32_firmware').get()).data();
    if (!meta || !allowedFirmwareUrl(meta.directUrl) || (req.body.url && req.body.url !== meta.directUrl) ||
      (version && version !== meta.version) || meta.sha256?.toUpperCase() !== sha256 || Number(meta.fileSizeBytes) !== stat.size ||
      typeof meta.signatureHex !== 'string' || !/^[0-9a-f]+$/i.test(meta.signatureHex)) return res.sendStatus(409);
    const sent = await sendHubCommand(user.id, 'ota_update', { action: 'ota_update', url: meta.directUrl,
      version: meta.version, sha256, signatureHex: meta.signatureHex, size: stat.size }, user.data);
    res.status(sent ? 202 : 503).json({ success: sent });
  } catch (err: any) {
    res.status(500).json({ success: false, error: err.message });
  }
});

/**
 * @route   POST /api/v1/hub/ota/upload
 * @desc    Tải lên file firmware binary (.bin) mới lên Server (Yêu cầu Admin Auth)
 */
hubRouter.post('/ota/upload', observeActivity('release.upload'), requireAdminAuth, async (req: Request, res: Response) => {
  try {
    const { base64Data, version, buildNumber } = req.body;
    if (typeof base64Data !== 'string' || base64Data.length === 0) {
      return res.status(400).json({ success: false, error: 'Thiếu dữ liệu base64Data của file firmware' });
    }
    const MAX_FIRMWARE_BYTES = 2 * 1024 * 1024;
    const MAX_BASE64_LENGTH = Math.ceil(MAX_FIRMWARE_BYTES / 3) * 4 + 16;
    if (base64Data.length > MAX_BASE64_LENGTH || !/^[A-Za-z0-9+/]*={0,2}$/.test(base64Data)) {
      return res.status(413).json({ success: false, error: 'Firmware vượt quá kích thước hoặc định dạng cho phép.' });
    }
    const firmwareDir = path.resolve(__dirname, '../../../public/firmware/esp32');
    if (!fs.existsSync(firmwareDir)) {
      fs.mkdirSync(firmwareDir, { recursive: true });
    }

    const firmwareFile = path.join(firmwareDir, 'firmware.bin');
    const buffer = Buffer.from(base64Data, 'base64');
    if (buffer.length === 0 || buffer.length > MAX_FIRMWARE_BYTES) {
      return res.status(413).json({ success: false, error: 'Firmware vượt quá kích thước cho phép.' });
    }
    const signResult = signFirmwareBinary(buffer);
    const sha256 = signResult.sha256;
    const signatureHex = signResult.sigHex;
    const config = getCurrentServerConfig();
    const directUrl = `${config.serverBaseUrl}/public/firmware/esp32/firmware.bin`;

    if (!allowedFirmwareUrl(directUrl)) return res.status(409).json({ success: false, error: 'PUBLIC_HTTPS_ORIGIN_REQUIRED' });
    const tempFile = `${firmwareFile}.tmp-${process.pid}-${Date.now()}`;
    fs.writeFileSync(tempFile, buffer, { flag: 'wx', mode: 0o600 });
    fs.renameSync(tempFile, firmwareFile);

    const meta = {
      version: version || '1.7.9',
      buildNumber: Number(buildNumber) || 178,
      fileName: 'firmware.bin',
      fileSizeBytes: buffer.length,
      sha256,
      signatureHex,
      signatureAlgorithm: signResult.algorithm,
      directUrl,
      lastDeployedAt: new Date().toISOString(),
    };

    if (db) {
      await db.collection('system_config').doc('esp32_firmware').set(meta, { merge: true });
    }

    addLog('[OTA]', `📦 Đã tải lên và lưu trữ Firmware ESP32 mới (v${meta.version}, ${buffer.length} bytes)`, 'info');

    res.json({
      success: true,
      message: 'Đã tải lên và xuất bản Firmware ESP32 thành công!',
      data: {
        version: meta.version,
        buildNumber: meta.buildNumber,
        fileName: meta.fileName,
        fileSizeBytes: meta.fileSizeBytes,
        sha256: meta.sha256,
        signatureAlgorithm: meta.signatureAlgorithm,
        directUrl: meta.directUrl,
        lastDeployedAt: meta.lastDeployedAt,
      },
    });
  } catch (err: any) {
    res.status(500).json({ success: false, error: err.message });
  }
});

/**
 * @route   POST /api/v1/hub/ota/deploy-build
 * @desc    Tự động triển khai file build gần nhất từ PlatformIO lên Server OTA pool (Yêu cầu Admin Auth)
 */
hubRouter.post('/ota/deploy-build', observeActivity('release.deploy'), requireAdminAuth, async (req: Request, res: Response) => {
  try {
    const buildPath = path.resolve(__dirname, '../../../../esp32_1/.pio/build/esp32dev/firmware.bin');
    if (!fs.existsSync(buildPath)) {
      return res.status(404).json({ success: false, error: 'Không tìm thấy file firmware.bin được biên dịch trong esp32_1/.pio/build' });
    }

    const firmwareDir = path.resolve(__dirname, '../../../public/firmware/esp32');
    if (!fs.existsSync(firmwareDir)) {
      fs.mkdirSync(firmwareDir, { recursive: true });
    }

    const firmwareFile = path.join(firmwareDir, 'firmware.bin');
    const buffer = fs.readFileSync(buildPath);
    const signature = signFirmwareBinary(buffer);
    const sha256 = signature.sha256;
    const config = getCurrentServerConfig();
    const directUrl = config.serverBaseUrl + '/public/firmware/esp32/firmware.bin';
    if (!allowedFirmwareUrl(directUrl)) return res.status(409).json({ success: false, error: 'PUBLIC_HTTPS_ORIGIN_REQUIRED' });
    fs.writeFileSync(firmwareFile, buffer);

    const meta = {
      version: req.body?.version || '1.7.9',
      buildNumber: req.body?.buildNumber || 179,
      fileName: 'firmware.bin',
      fileSizeBytes: buffer.length,
      signatureHex: signature.sigHex,
      signatureAlgorithm: signature.algorithm,
      sha256,
      directUrl,
      lastDeployedAt: new Date().toISOString(),
    };

    if (db) {
      await db.collection('system_config').doc('esp32_firmware').set(meta, { merge: true });
    }

    addLog('[OTA]', `⚡ Triển khai bản build PlatformIO gần nhất vào kho OTA Server (${buffer.length} bytes)`, 'info');

    res.json({
      success: true,
      message: 'Đã triển khai bản build PlatformIO vào kho OTA Server thành công!',
      data: meta,
    });
  } catch (err: any) {
    res.status(500).json({ success: false, error: err.message });
  }
});

/**
 * @route   POST /api/v1/hub/ota/publish
 * @desc    Xuất bản và phát hành phiên bản Firmware ESP32 mới từ Web Admin (Yêu cầu Admin Auth)
 */
hubRouter.post('/ota/publish', observeActivity('release.publish'), requireAdminAuth, async (req: Request, res: Response) => {
  try {
    const { 
      version, 
      buildNumber, 
      directUrl, 
      sha256: reqSha256, 
      fileSizeBytes: reqSize, 
      releaseNotesVi, 
      triggerFleetOta 
    } = req.body;

    const firmwareDir = path.resolve(__dirname, '../../../public/firmware/esp32');
    const firmwareFile = path.join(firmwareDir, 'firmware.bin');
    let localExists = fs.existsSync(firmwareFile);
    let localSize = 0;
    let localSha256 = '';

    if (localExists) {
      try {
        const stat = fs.statSync(firmwareFile);
        localSize = stat.size;
        const buf = fs.readFileSync(firmwareFile);
        localSha256 = crypto.createHash('sha256').update(buf).digest('hex').toUpperCase();
      } catch (readErr: any) {
        console.warn('[OTA] Không thể đọc file firmware local:', readErr.message);
      }
    }

    const finalVersion = (version || '2.5.5').trim();
    const finalBuildNumber = Number(buildNumber) || 199;
    const finalDirectUrl = (directUrl || 'https://github.com/dtt09/ma_nguon_ZenHome/releases/latest/download/firmware.bin').trim();
    if (!allowedFirmwareUrl(finalDirectUrl)) return res.sendStatus(400);
    if (!localExists || localSize <= 0 || !localSha256) {
      return res.status(409).json({ success: false, error: 'Không có firmware local đã xác minh để xuất bản.' });
    }
    const finalSha256 = localSha256;
    const finalSize = localSize;
    if (reqSha256 && String(reqSha256).trim().toUpperCase() !== localSha256) {
      return res.status(400).json({ success: false, error: 'SHA-256 do client cung cấp không khớp artifact local.' });
    }
    if (reqSize !== undefined && Number(reqSize) !== localSize) {
      return res.status(400).json({ success: false, error: 'Kích thước do client cung cấp không khớp artifact local.' });
    }
    const finalNotes = (releaseNotesVi || '').trim();
    const nowIso = new Date().toISOString();

    let calculatedSigHex = '';
    if (localExists && fs.existsSync(firmwareFile)) {
      try {
        const buf = fs.readFileSync(firmwareFile);
        const signResult = signFirmwareBinary(buf);
        calculatedSigHex = signResult.sigHex;
      } catch (e: any) {
        console.warn('[OTA PUBLISH] Không thể tạo chữ ký số firmware:', e.message);
      }
    }
    const requestedSignature = (req.body?.signatureHex || req.body?.signature || '').trim();
    if (requestedSignature && (!/^(?:[a-f\d]{2}){1,144}$/i.test(requestedSignature) ||
      !crypto.verify('sha256', fs.readFileSync(firmwareFile), crypto.createPublicKey(getFirmwarePrivateKeyPem()), Buffer.from(requestedSignature, 'hex')))) {
      return res.status(400).json({ success: false, error: 'Chữ ký do client cung cấp không khớp artifact local.' });
    }
    if (!calculatedSigHex) {
      return res.status(409).json({ success: false, error: 'Không thể tạo chữ ký firmware từ artifact local.' });
    }
    const finalSigHex = calculatedSigHex;

    const meta = {
      version: finalVersion,
      buildNumber: finalBuildNumber,
      directUrl: finalDirectUrl,
      sha256: finalSha256,
      signatureHex: finalSigHex,
      fileSizeBytes: finalSize,
      fileName: 'firmware.bin',
      releaseNotesVi: finalNotes,
      lastDeployedAt: nowIso,
      supportedHardware: 'ESP32 (min_spiffs.csv dual OTA)',
      publishedAt: nowIso,
    };

    await db.collection('system_config').doc('esp32_firmware').set(meta, { merge: true });

    addLog('[OTA]', `🚀 Đã phát hành phiên bản Firmware ESP32 v${finalVersion} (Build ${finalBuildNumber})!`, 'success');

    let dispatchedCount = 0;
    let unavailableCount = 0;
    if (triggerFleetOta === true) {
      const bindings = await db.collection('hub_bindings').get();
      for (const binding of bindings.docs) {
        const sent = await sendHubCommand(binding.get('homeId'), 'ota_update', { action: 'ota_update',
          url: finalDirectUrl, version: finalVersion, sha256: finalSha256, signatureHex: finalSigHex, size: finalSize });
        if (sent) dispatchedCount++; else unavailableCount++;
      }
    }
    res.json({
      success: true,
      message: `Đã phát hành Firmware ESP32 v${finalVersion} (Build ${finalBuildNumber}) thành công!${dispatchedCount > 0 ? ` Đã gửi lệnh OTA tới ${dispatchedCount} Hub.` : ''}`,
      data: meta,
      dispatchedCount, unavailableCount,
    });
  } catch (err: any) {
    res.status(500).json({ success: false, error: err.message });
  }
});

/**
 * @route   POST /api/v1/hub/provision/client-cert
 * @desc    Cấp phát cặp chứng chỉ mTLS X.509 (/client_cert.pem và /client_key.pem) cho Hub ESP32
 */
hubRouter.post('/provision/client-cert', observeActivity('device.cert'), actionLimiter, async (req: Request, res: Response) => {
  try {
    const { macAddress, homeId, keyType, validityDays } = req.body;
    if (!macAddress) {
      return res.status(400).json({ success: false, error: 'Thiếu tham số macAddress.' });
    }
    const cleanMac = physicalMac(macAddress);
    if (!cleanMac) return res.sendStatus(400);
    const user = await findUser(homeId || req.user?.uid);
    if (!user || !checkOwnerOrAdminPermission(req, user)) return res.sendStatus(403);
    const effectiveHomeId = user.id;
    const binding = await db.collection('hub_bindings').doc(cleanMac).get();
    if (!matchesHubBinding(user.id, user.data, cleanMac, binding.data())) return res.sendStatus(403);
    if (validityDays !== undefined && (!Number.isInteger(validityDays) || validityDays < 1 || validityDays > 365)) return res.sendStatus(400);
    res.set('Cache-Control', 'no-store');

    const certPackage = generateHubClientCert(cleanMac, effectiveHomeId, {
      keyType: keyType === 'rsa' ? 'rsa' : 'ec',
      validityDays: Number(validityDays) || 365,
    });

    addLog('[mTLS]', `🔒 Đã cấp phát chứng chỉ số mTLS X.509 mới cho Hub ${cleanMac} (Home: ${effectiveHomeId})`, 'success');

    res.json({
      success: true,
      data: certPackage,
      instructions: {
        certPath: '/client_cert.pem',
        keyPath: '/client_key.pem',
        caPath: '/ca.pem',
      },
    });
  } catch (err: any) {
    res.status(500).json({ success: false, error: err.message });
  }
});

/**
 * @route   POST /api/v1/hub/verify/client-cert
 * @desc    Xác thực chữ ký và tính hợp lệ của chứng chỉ X.509 do Hub gửi lên
 */
hubRouter.post('/verify/client-cert', authenticateToken, async (req: Request, res: Response) => {
  try {
    const { clientCertPem } = req.body;
    if (!clientCertPem) {
      return res.status(400).json({ success: false, error: 'Thiếu clientCertPem.' });
    }

    const isValid = verifyHubClientCertificate(clientCertPem);
    res.json({
      success: true,
      valid: isValid,
    });
  } catch (err: any) {
    res.status(500).json({ success: false, error: err.message });
  }
});

/**
 * @route   GET /api/v1/hub/ca-cert
 * @desc    Tải chứng chỉ ZenHome IoT Root CA công khai để ESP32 lưu vào /ca.pem
 */
hubRouter.get('/ca-cert', (req: Request, res: Response) => {
  try {
    const { caCertPem } = getOrCreateRootCa();
    res.setHeader('Content-Type', 'application/x-pem-file');
    res.setHeader('Content-Disposition', 'attachment; filename="ca.pem"');
    res.send(caCertPem);
  } catch (err: any) {
    res.status(500).json({ success: false, error: err.message });
  }
});
