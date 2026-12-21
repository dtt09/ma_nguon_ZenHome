import { FieldValue, type DocumentSnapshot, type Firestore } from 'firebase-admin/firestore';
import type { Auth } from 'firebase-admin/auth';
import { deleteSubHome } from './homeMembership';

// The request stays in Firestore until both Firestore and Auth cleanup finish.
// A persisted tombstone lets a restarted worker resume after removing the profile.
export async function processAccountDeletion(db: Firestore, auth: Pick<Auth, 'deleteUser'>, request: DocumentSnapshot) {
  const name = request.id;
  const uid = request.get('uid');
  const users = db.collection('users');
  const root = users.doc(name);
  const retired = db.collection('home_tombstones').doc(name);
  const authorized = await db.runTransaction(async tx => {
    const [current, home, tombstone] = await tx.getAll(request.ref, root, retired);
    if (!current.exists || current.get('uid') !== uid) return false;
    if (typeof uid !== 'string' || !uid || (home.exists
      ? home.get('isSubHome') === true || home.get('uid') !== uid
      : tombstone.get('kind') !== 'account' || tombstone.get('ownerUid') !== uid)) {
      tx.delete(request.ref);
      return false;
    }
    return true;
  });
  if (!authorized) return;

  const owned = await users.where('uid', '==', uid).get();
  if (owned.docs.some(doc => doc.id !== name && doc.get('isSubHome') !== true)) {
    throw new Error('Có nhiều hồ sơ chính cùng UID. Cần đối chiếu trước khi xóa tài khoản.');
  }
  for (const home of owned.docs) {
    if (home.id !== name) await deleteSubHome(db, home.id, uid);
  }
  // A previous invocation may have stopped after tombstoning a secondary home.
  const retiredHomes = await retired.parent.where('ownerUid', '==', uid).get();
  for (const home of retiredHomes.docs) {
    if (home.get('kind') === 'subhome' && !owned.docs.some(doc => doc.id === home.id)) {
      await deleteSubHome(db, home.id, uid);
    }
  }

  await db.runTransaction(async tx => {
    const [home, tombstone, identity] = await tx.getAll(root, retired, db.collection('membership_identities').doc(uid));
    if (!home.exists && tombstone.get('ownerUid') === uid && tombstone.get('kind') === 'account') return;
    if (home.get('uid') !== uid || home.get('isSubHome') === true) throw new Error('Hồ sơ chính đã thay đổi.');
    const remaining = await tx.get(users.where('uid', '==', uid));
    if (remaining.size !== 1 || remaining.docs[0].id !== name) throw new Error('Danh sách nhà đang thay đổi.');
    const bindings = await tx.get(db.collection('hub_bindings').where('homeId', '==', name));
    for (const binding of bindings.docs) if (binding.get('ownerUid') === uid) tx.delete(binding.ref);
    tx.delete(db.collection('hub_enrollments').doc(name));
    if (identity.get('username') === name) tx.delete(identity.ref);
    tx.set(retired, { kind: 'account', ownerUid: uid, deletedAt: FieldValue.serverTimestamp() });
    tx.delete(root);
  });
  await db.recursiveDelete(root);
  try {
    await auth.deleteUser(uid);
  } catch (error) {
    if ((error as { code?: string }).code !== 'auth/user-not-found') throw error;
  }
  await request.ref.delete();
}
