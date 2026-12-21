import fs from 'fs';
import { createRequire } from 'node:module';
const { verifyApkRelease } = createRequire(import.meta.url)('../scripts/verify_apk_release.cjs');
const { verifyFirmwareRelease } = createRequire(import.meta.url)('../scripts/verify_firmware_release.cjs');
import path from 'path';
import crypto from 'crypto';
import { fileURLToPath } from 'url';
import { db, FieldValue } from './server/core/firebase';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const ROOT_DIR = path.resolve(__dirname, '..');

function computeSha256(filePath: string): string {
  if (!fs.existsSync(filePath)) return '';
  const buf = fs.readFileSync(filePath);
  return crypto.createHash('sha256').update(buf).digest('hex').toUpperCase();
}

async function updateFirestore() {
  if (!db) {
    console.error('❌ Cloud Firestore chưa được khởi tạo!');
    process.exit(1);
  }

  // 1. Đọc thông tin phiên bản App
  let appVersion = '1.8.14';
  let appBuild = 201;
  const pubspecPath = path.join(ROOT_DIR, 'zenhome_app', 'pubspec.yaml');
  if (fs.existsSync(pubspecPath)) {
    const raw = fs.readFileSync(pubspecPath, 'utf8');
    const m = raw.match(/^version:\s*([^\r\n]+)/m);
    if (m && m[1]) {
      const parts = m[1].trim().split('+');
      appVersion = parts[0];
      appBuild = parseInt(parts[1] || '201', 10);
    }
  }

  // 2. Đọc thông tin phiên bản Firmware ESP32
  let espVersion = '2.5.8';
  let espBuild = 202;
  const configHeaderPath = path.join(ROOT_DIR, 'esp32_1', 'include', 'config_manager.h');
  if (fs.existsSync(configHeaderPath)) {
    const raw = fs.readFileSync(configHeaderPath, 'utf8');
    const mv = raw.match(/#define\s+FIRMWARE_VERSION_STR\s+"([^"]+)"/);
    const mb = raw.match(/#define\s+FIRMWARE_BUILD_NUM\s+([0-9]+)/);
    if (mv && mv[1]) espVersion = mv[1].trim();
    if (mb && mb[1]) espBuild = parseInt(mb[1].trim(), 10);
  }

  // 3. Đường dẫn các file nhị phân
  const apkPath = path.join(ROOT_DIR, 'ZenHome_Release.apk');
  const espPath = path.join(ROOT_DIR, 'firmware.bin');

  const includeApp = !process.argv.includes('--only-esp');
  const includeHub = !process.argv.includes('--only-apk');
  if (!includeApp && !includeHub) throw new Error('Conflicting artifact flags');
  if (includeApp) verifyApkRelease(apkPath);
  const apkSize = includeApp ? fs.statSync(apkPath).size : 0;
  const apkSha = includeApp ? computeSha256(apkPath) : '';
  let espSha = '', espSig = '', espSize = 0;
  if (includeHub) {
    const metadata = JSON.parse(fs.readFileSync(path.join(ROOT_DIR, 'release_metadata.json'), 'utf8'));
    const bytes = fs.readFileSync(espPath);
    espSig = metadata.sig;
    espSha = verifyFirmwareRelease(bytes, espSig);
    espSize = bytes.length;
    if (espSha !== String(metadata.sha256).toUpperCase() || espSize !== metadata.fileSizeBytes) {
      throw new Error('Signed firmware metadata differs from binary');
    }
  }

  // 4. Cập nhật system_config/app_version
  if (includeApp) {
    await db.collection('system_config').doc('app_version').set({
      latestVersion: appVersion,
      latestBuildNumber: appBuild,
      minVersion: '1.8.0',
      minBuildNumber: 180,
      titleVi: `Bản Cập Nhật ZenHome v${appVersion} (Liquid Glass UI/UX & Tối Ưu Hiệu Năng 60/120 FPS)`,
      titleEn: `ZenHome Update v${appVersion} (Liquid Glass Optical UI/UX & 60/120 FPS Optimization)`,
      releaseNotesVi: `• Nâng cấp giao diện Kính Lỏng (Liquid Glass) sang trọng: Viền bắt sáng Specular Border 0.9px siêu mảnh, loại bỏ neon glow và nền đục nhão.\n• Tối ưu hiệu năng 60/120 FPS với kiến trúc Hybrid Glass: Sử dụng Lightweight Glass và RepaintBoundary cho thẻ thiết bị, loại bỏ BackdropFilter lồng nhau khi cuộn.\n• Thẻ thời tiết Light Mode tăng cường tương phản cao (WCAG AAA), icon thời tiết rực rỡ và sắc nét.\n• Khắc phục triệt để lỗi tràn chữ: Tái cấu trúc header lời chào ("Chào buổi chiều"), sửa lỗi cắt cụt chữ "Titanium" ở bảng màu chủ đề.\n• Sửa lỗi hiển thị "{count} ngôi nhà" trong cài đặt và bổ sung khoảng đệm đáy an toàn (bottom padding 130px) chống che khuất bởi thanh điều hướng đáy.`,
      releaseNotesEn: `• Premium Liquid Glass Optical Polish: 0.9px Specular Border with refractive gradient, elimination of neon glow and muddy backgrounds.\n• 60/120 FPS Performance with Hybrid Glass Architecture: Lightweight Glass and RepaintBoundary on device cards, zero nested BackdropFilters in scroll views.\n• Weather Card Light Mode contrast upgrade (WCAG AAA) with vivid weather icons.\n• Complete text truncation & overflow fixes: Tiered header greeting layout, resolved horizontal theme preset clipping for "Titanium".\n• Fixed "{count} homes" formatting bug in settings and added 130px bottom clearance to prevent floating navbar underlap.`,
      downloadUrl: 'https://github.com/dtt09/ma_nguon_ZenHome/releases/latest',
      directApkUrl: 'https://github.com/dtt09/ma_nguon_ZenHome/releases/latest/download/ZenHome_Release.apk',
      isForceUpdate: false,
      fileSizeBytes: apkSize,
      sha256: apkSha,
      publishedAt: new Date().toISOString(),
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
    console.log(`✅ Đã cập nhật Firestore system_config/app_version -> v${appVersion} (Build ${appBuild})`);

  }

  // 5. Cập nhật system_config/esp32_firmware
  if (includeHub) {
    await db.collection('system_config').doc('esp32_firmware').set({
      version: espVersion,
      buildNumber: espBuild,
      directUrl: 'https://github.com/dtt09/ma_nguon_ZenHome/releases/latest/download/firmware.bin',
      fileSizeBytes: espSize,
      sha256: espSha,
      sig: espSig,
      signatureHex: espSig,
      exists: true,
      changelog: `Bản cập nhật v${espVersion} (Build ${espBuild}): Bản vá bảo mật toàn diện Cloudflare Audit. Bắt buộc chữ ký số ECDSA P-256 khi OTA, loại bỏ bypass IP subnet LAN, nâng cấp mã hóa AES-256 CTR`,
      lastDeployedAt: new Date().toISOString(),
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
    console.log(`✅ Đã cập nhật Firestore system_config/esp32_firmware -> v${espVersion} (Build ${espBuild})`);

  }
  if (!includeApp) return;

  // 6. Cập nhật version.json cho server
  const versionJsonPath = path.join(ROOT_DIR, 'zenhome-server', 'public', 'downloads', 'version.json');
  const versionJsonData = {
    version: appVersion,
    buildNumber: appBuild,
    minVersion: '1.8.0',
    minBuildNumber: 180,
    titleVi: `Bản Cập Nhật ZenHome v${appVersion} (Liquid Glass UI/UX & Tối Ưu Hiệu Năng 60/120 FPS)`,
    titleEn: `ZenHome Update v${appVersion} (Liquid Glass Optical UI/UX & 60/120 FPS Optimization)`,
    releaseNotesVi: `• Nâng cấp giao diện Kính Lỏng (Liquid Glass) sang trọng: Viền bắt sáng Specular Border 0.9px siêu mảnh, loại bỏ neon glow và nền đục nhão.\n• Tối ưu hiệu năng 60/120 FPS với kiến trúc Hybrid Glass: Sử dụng Lightweight Glass và RepaintBoundary cho thẻ thiết bị, loại bỏ BackdropFilter lồng nhau khi cuộn.\n• Thẻ thời tiết Light Mode tăng cường tương phản cao (WCAG AAA), icon thời tiết rực rỡ và sắc nét.\n• Khắc phục triệt để lỗi tràn chữ: Tái cấu trúc header lời chào ("Chào buổi chiều"), sửa lỗi cắt cụt chữ "Titanium" ở bảng màu chủ đề.\n• Sửa lỗi hiển thị "{count} ngôi nhà" trong cài đặt và bổ sung khoảng đệm đáy an toàn (bottom padding 130px) chống che khuất bởi thanh điều hướng đáy.`,
    releaseNotesEn: `• Premium Liquid Glass Optical Polish: 0.9px Specular Border with refractive gradient, elimination of neon glow and muddy backgrounds.\n• 60/120 FPS Performance with Hybrid Glass Architecture: Lightweight Glass and RepaintBoundary on device cards, zero nested BackdropFilters in scroll views.\n• Weather Card Light Mode contrast upgrade (WCAG AAA) with vivid weather icons.\n• Complete text truncation & overflow fixes: Tiered header greeting layout, resolved horizontal theme preset clipping for "Titanium".\n• Fixed "{count} homes" formatting bug in settings and added 130px bottom clearance to prevent floating navbar underlap.`,
    downloadUrl: 'https://github.com/dtt09/ma_nguon_ZenHome/releases/latest/download/ZenHome_Release.apk',
    directApkUrl: 'https://github.com/dtt09/ma_nguon_ZenHome/releases/latest/download/ZenHome_Release.apk',
    isForceUpdate: false,
    fileSizeBytes: apkSize,
    sha256: apkSha,
    publishedAt: new Date().toISOString()
  };
  fs.writeFileSync(versionJsonPath, JSON.stringify(versionJsonData, null, 2), 'utf8');
  console.log(`✅ Đã đồng bộ ${versionJsonPath}`);

  process.exit(0);
}

updateFirestore().catch(err => {
  console.error('❌ Lỗi cập nhật Firestore:', err);
  process.exit(1);
});
