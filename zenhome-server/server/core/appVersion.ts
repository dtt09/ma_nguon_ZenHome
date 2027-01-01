import type { DocumentSnapshot, Firestore } from 'firebase-admin/firestore';

export class AppVersionError extends Error {
  constructor(public readonly status: 400 | 409, message: string) {
    super(message);
  }
}

// Use Firestore's write time, including nanoseconds, even for older releases
// that have no publishedAt field. A missing document can be created only once.
export function appVersionRevision(snapshot: Pick<DocumentSnapshot, 'updateTime'>): string {
  const time = snapshot.updateTime;
  return time ? `${time.seconds}.${time.nanoseconds}` : 'new';
}

const textFields = [
  'latestVersion', 'minVersion', 'titleVi', 'titleEn', 'releaseNotesVi',
  'releaseNotesEn', 'downloadUrl', 'directApkUrl',
] as const;

export async function saveAppVersion(db: Firestore, defaults: Record<string, unknown>, input: any) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) {
    throw new AppVersionError(400, 'Dữ liệu phiên bản không hợp lệ.');
  }
  const patch: Record<string, unknown> = {};
  for (const key of textFields) {
    if (input[key] === undefined) continue;
    if (typeof input[key] !== 'string') throw new AppVersionError(400, `Trường ${key} phải là văn bản.`);
    patch[key] = input[key].trim();
  }
  for (const key of ['latestBuildNumber', 'minBuildNumber']) {
    if (input[key] === undefined) continue;
    const value = input[key];
    if (!Number.isSafeInteger(value) || value < (key === 'latestBuildNumber' ? 1 : 0)) {
      throw new AppVersionError(400, `Trường ${key} không hợp lệ.`);
    }
    patch[key] = value;
  }
  if (input.isForceUpdate !== undefined) {
    if (typeof input.isForceUpdate !== 'boolean') throw new AppVersionError(400, 'Cờ bắt buộc cập nhật không hợp lệ.');
    patch.isForceUpdate = input.isForceUpdate;
  }
  if (!Object.keys(patch).length || patch.latestVersion === '') {
    throw new AppVersionError(400, 'Thiếu thông tin phiên bản.');
  }

  const ref = db.collection('system_config').doc('app_version');
  return db.runTransaction(async tx => {
    const snapshot = await tx.get(ref);
    // Existing API clients may post a partial update without an editor revision.
    if (input.revision !== undefined && input.revision !== appVersionRevision(snapshot)) {
      throw new AppVersionError(409, 'Phiên bản đã thay đổi. Hãy tải lại trước khi phát hành.');
    }
    const next: Record<string, unknown> = { ...(snapshot.data() ?? defaults), ...patch, publishedAt: new Date().toISOString() };
    if (Number(next.minBuildNumber) > Number(next.latestBuildNumber)) {
      throw new AppVersionError(400, 'Build tối thiểu không thể lớn hơn build mới nhất.');
    }
    tx.set(ref, next, { merge: true });
    return next;
  });
}
