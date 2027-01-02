import { createHash } from 'node:crypto';
import type { Firestore, QueryDocumentSnapshot, Query, Transaction } from 'firebase-admin/firestore';

export const userSubcollections = ['device_states', 'scenes', 'schedules', 'alerts', 'history'];
const profileFields = ['displayName', 'email', 'phoneNumber', 'birthday', 'language', 'devices', 'rooms', 'createdAt'];
const rootCollections = ['users', 'server_schedules', 'server_timers'];

export function backedUpProfile(profile: Record<string, unknown>) {
  return Object.fromEntries(profileFields.filter(key => Object.prototype.hasOwnProperty.call(profile, key)).map(key => [key, profile[key]]));
}

export function validDocId(id: unknown): id is string {
  return typeof id === 'string' && !!id && id !== '.' && id !== '..' && !id.includes('/') && !id.startsWith('__');
}

async function collectUser(doc: QueryDocumentSnapshot) {
  const subcollections: Record<string, Record<string, unknown>[]> = {};
  await Promise.all(userSubcollections.map(async name => {
    let query: Query = doc.ref.collection(name);
    if (name === 'history') query = query.orderBy('timestamp', 'desc').limit(50);
    const snap = await query.get();
    if (snap.docs.length) subcollections[name] = snap.docs.map(row => ({ ...row.data(), id: row.id }));
  }));
  return { id: doc.id, ...backedUpProfile(doc.data()), uid: doc.get('uid') ?? null, subcollections };
}

// Do not publish or rotate a snapshot unless every selected Firestore read completed.
export async function collectBackupData(db: Firestore) {
  const users = (await db.collection('users').get()).docs;
  const data: Record<string, Record<string, unknown>[]> = { users: [] };
  let totalDocuments = 0;
  for (let start = 0; start < users.length; start += 8) {
    const batch = await Promise.all(users.slice(start, start + 8).map(collectUser));
    for (const profile of batch) {
      data.users.push(profile);
      totalDocuments++;
      for (const docs of Object.values(profile.subcollections)) totalDocuments += docs.length;
    }
  }
  for (const name of rootCollections.slice(1)) {
    const snap = await db.collection(name).get();
    data[name] = snap.docs.map(doc => ({ ...doc.data(), id: doc.id }));
    totalDocuments += snap.docs.length;
  }
  return { data, totalDocuments };
}

export class BackupFileError extends Error {
  constructor(readonly status: 404 | 409 | 422) {
    super({
      404: 'Không tìm thấy tệp sao lưu trên máy chủ này.',
      409: 'Tệp đã thay đổi. Hãy xem lại trước khi khôi phục.',
      422: 'Tệp sao lưu thiếu dữ liệu, sai định dạng hoặc không khớp số tài liệu.',
    }[status]);
  }
}

interface BackupDocument extends Record<string, unknown> { id: string }
interface BackupProfile extends BackupDocument { subcollections: Record<string, BackupDocument[]> }

function record(value: unknown): value is Record<string, unknown> {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function documents(value: unknown): BackupDocument[] {
  if (!Array.isArray(value)) throw new BackupFileError(422);
  const ids = new Set<string>();
  for (const doc of value) {
    if (!record(doc) || !validDocId(doc.id) || ids.has(doc.id)) throw new BackupFileError(422);
    ids.add(doc.id);
  }
  return value;
}

// Validate the exact bytes that will be restored. The preview contains counts only.
export function inspectBackup(raw: Buffer, id: string, expectedRevision?: string) {
  const revision = createHash('sha256').update(raw).digest('hex');
  if (expectedRevision !== undefined && revision !== expectedRevision) throw new BackupFileError(409);
  let parsed: unknown;
  try {
    parsed = JSON.parse(raw.toString('utf8'));
  } catch {
    throw new BackupFileError(422);
  }
  if (!record(parsed) || parsed.backupId !== id.replace(/\.json$/, '')
      || typeof parsed.createdAt !== 'string' || !Number.isFinite(Date.parse(parsed.createdAt))
      || !record(parsed.data)) throw new BackupFileError(422);
  const source = parsed.data;
  if (Object.keys(source).some(name => !rootCollections.includes(name))) throw new BackupFileError(422);
  let related = 0;
  let missingUid = 0;
  const users: BackupProfile[] = documents(source.users).map(user => {
    if (!record(user.subcollections)) throw new BackupFileError(422);
    if (typeof user.uid !== 'string' || !user.uid.trim()) missingUid++;
    const subcollections: BackupProfile['subcollections'] = {};
    for (const [name, rows] of Object.entries(user.subcollections)) {
      if (!userSubcollections.includes(name)) throw new BackupFileError(422);
      subcollections[name] = documents(rows);
      related += subcollections[name].length;
    }
    return { ...user, subcollections };
  });
  const data = {
    users, server_schedules: documents(source.server_schedules), server_timers: documents(source.server_timers),
  };
  const counts = {
    profiles: users.length, related,
    schedules: data.server_schedules.length, timers: data.server_timers.length,
  };
  const totalDocuments = counts.profiles + related + counts.schedules + counts.timers;
  if (totalDocuments !== parsed.totalDocuments) throw new BackupFileError(422);
  return {
    data, preview: {
      revision, createdAt: parsed.createdAt, sizeBytes: raw.length, totalDocuments, counts, missingUid,
    },
  };
}

export type BackupPreview = ReturnType<typeof inspectBackup>['preview'];

// Recheck ownership inside every transaction, including subsequent batches of a large home.
export async function restoreProfile(db: Firestore, user: BackupProfile) {
  if (typeof user.uid !== 'string' || !user.uid.trim()) return 0;
  const ref = db.collection('users').doc(user.id);
  const profile = backedUpProfile(user);
  const writes: Array<(tx: Transaction) => void> = [];
  if (Object.keys(profile).length) writes.push(tx => tx.update(ref, profile));
  for (const [name, rows] of Object.entries(user.subcollections)) {
    for (const { id, ...values } of rows) {
      writes.push(tx => tx.set(ref.collection(name).doc(id), values, { merge: true }));
    }
  }
  let restored = 0;
  while (restored < writes.length) {
    const batch = writes.slice(restored, restored + 350);
    const matched = await db.runTransaction(async tx => {
      const current = await tx.get(ref);
      if (!current.exists || current.get('uid') !== user.uid) return false;
      for (const write of batch) write(tx);
      return true;
    });
    if (!matched) break;
    restored += batch.length;
  }
  return restored;
}
