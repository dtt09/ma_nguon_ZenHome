import { parseDeviceBaseTopic, resolveRegisteredDevice } from './deviceAuthorization';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { db } from './firebase';
import { addBackup, addLog, BackupRecord } from '../zenhomeState';
import {
  BackupFileError, collectBackupData, inspectBackup, restoreProfile,
} from './backupSnapshot';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const BACKUPS_DIR = path.resolve(__dirname, '../data/backups');

/**
 * Xoay vòng và dọn dẹp các tệp backup cũ, giữ lại tối đa maxKeep bản (Mặc định: 15)
 * Ngăn chặn tuyệt đối việc tràn bộ nhớ đĩa cứng (Disk Exhaustion)
 */
export function pruneOldBackupFiles(maxKeep: number = 15): void {
  try {
    if (!fs.existsSync(BACKUPS_DIR)) return;
    const files = fs.readdirSync(BACKUPS_DIR)
      .filter(f => f.startsWith('ZENHOME_BACKUP_') && f.endsWith('.json'))
      .map(f => {
        const fullPath = path.join(BACKUPS_DIR, f);
        const stat = fs.statSync(fullPath);
        return { name: f, fullPath, mtime: stat.mtimeMs };
      })
      .sort((a, b) => b.mtime - a.mtime);

    if (files.length > maxKeep) {
      const toDelete = files.slice(maxKeep);
      for (const item of toDelete) {
        try {
          fs.unlinkSync(item.fullPath);
          console.log(`[BACKUP RETENTION] 🗑️ Đã xoay vòng xóa bản backup cũ trên đĩa: ${item.name}`);
        } catch (_) {}
      }
    }
  } catch (err: any) {
    console.warn('[BACKUP RETENTION] Lỗi khi dọn dẹp file backup cũ:', err.message);
  }
}

let creating: Promise<BackupRecord> | undefined;
export function createRealDatabaseBackup(): Promise<BackupRecord> {
  return creating ??= createSnapshot().finally(() => { creating = undefined; });
}

async function createSnapshot(): Promise<BackupRecord> {
  const now = new Date();
  const backupId = `ZENHOME_BACKUP_${now.toISOString().replace(/[:.]/g, '-')}`;

  if (!fs.existsSync(BACKUPS_DIR)) {
    fs.mkdirSync(BACKUPS_DIR, { recursive: true });
  }

  const { data: exportedData, totalDocuments: totalDocs } = await collectBackupData(db);

  const filePath = path.join(BACKUPS_DIR, `${backupId}.json`);
  const tmpFilePath = path.join(BACKUPS_DIR, `.${backupId}.${Date.now()}.tmp`);

  const jsonContent = JSON.stringify({
    backupId,
    createdAt: now.toISOString(),
    displayTime: now.toLocaleString('vi-VN', { timeZone: 'Asia/Ho_Chi_Minh' }),
    totalDocuments: totalDocs,
    data: exportedData
  }, null, 2);

  // Ghi nguyên tử (Atomic Write)
  const temporary = await fs.promises.open(tmpFilePath, 'wx', 0o600);
  try {
    try {
      await temporary.writeFile(jsonContent, 'utf8');
      await temporary.sync();
    } finally {
      await temporary.close();
    }
    await fs.promises.rename(tmpFilePath, filePath);
  } catch (error) {
    await fs.promises.unlink(tmpFilePath).catch(() => {});
    throw error;
  }

  const sizeBytes = Buffer.byteLength(jsonContent, 'utf-8');
  const isoTime = now.toISOString();
  const displayTime = now.toLocaleString('vi-VN', { timeZone: 'Asia/Ho_Chi_Minh' });

  const record: BackupRecord = {
    id: backupId,
    timestamp: isoTime,
    displayTime,
    docCount: totalDocs,
    sizeBytes,
    collections: Object.keys(exportedData),
  };

  addBackup(record);
  pruneOldBackupFiles(15);

  addLog('[BACKEND]', `Tạo bản sao lưu dữ liệu Firestore thực tế thành công: ${backupId} (${totalDocs} tài liệu, ${sizeBytes} bytes, file: ${backupId}.json)`, 'success');

  return record;
}

export function getBackupFilePath(backupId: string): string | null {
  // Sanitize backupId để ngăn chặn Path Traversal
  if (!/^ZENHOME_BACKUP_[0-9TZ-]+(?:\.json)?$/.test(backupId)) return null;
  const filePath = path.join(BACKUPS_DIR, backupId.endsWith('.json') ? backupId : backupId + '.json');
  if (fs.existsSync(filePath)) {
    return filePath;
  }
  return null;
}

async function readSnapshot(backupId: string, revision?: string) {
  const file = getBackupFilePath(backupId);
  if (!file) throw new BackupFileError(404);
  const raw = await fs.promises.readFile(file);
  return inspectBackup(raw, backupId, revision);
}

export async function previewBackup(backupId: string) {
  return (await readSnapshot(backupId)).preview;
}

export async function restoreDatabaseFromBackup(backupId: string, revision?: string) {
  const { data, preview } = await readSnapshot(backupId, revision);
  let restoredCount = 0;

  for (const user of data.users) {
    restoredCount += await restoreProfile(db, user);
  }

  for (const rootCol of ['server_schedules', 'server_timers'] as const) {
    let batch = db.batch();
    let pending = 0;
    for (const { id, ...values } of data[rootCol]) {
      const topic = values.baseTopic;
      if (typeof topic !== 'string' || !parseDeviceBaseTopic(topic)) continue;
      const topicKey = topic.replace(/\//g, '___');
      if (rootCol === 'server_schedules' ? !id.startsWith(topicKey + '___') :
        ![topicKey + '_on', topicKey + '_off'].includes(id)) continue;
      if (!await resolveRegisteredDevice(topic)) continue;
      batch.set(db.collection(rootCol).doc(id), values, { merge: true });
      if (++pending >= 350) {
        await batch.commit();
        restoredCount += pending;
        batch = db.batch();
        pending = 0;
      }
    }
    if (pending > 0) {
      await batch.commit();
      restoredCount += pending;
    }
  }

  addLog('[BACKEND]', `Khôi phục thành công ${restoredCount} tài liệu Firestore từ bản sao lưu: ${backupId}`, 'success');
  return {
    success: true,
    restoredDocuments: restoredCount,
    skippedDocuments: preview.totalDocuments - restoredCount,
    message: `Đã khôi phục thành công ${restoredCount} tài liệu từ bản sao lưu ${backupId} vào Firestore!`
  };
}

