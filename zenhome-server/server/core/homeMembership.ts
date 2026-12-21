import { FieldValue, type DocumentData, type Firestore } from 'firebase-admin/firestore';
import { checkUserPermission, hasMemberDeviceAccess, canEditAutomation, normalizeMacAddress } from './accessPolicy';
import type { UserLookupResult } from '../utils/firestoreHelper';
import type { AuthenticatedUser } from '../middlewares/auth';

export class HomeError extends Error {
  constructor(readonly status: number, message: string) { super(message); }
}

export function validHomeDocumentId(id: unknown): id is string {
  return typeof id === 'string' && /^[a-zA-Z0-9_@.-]{1,128}$/.test(id) && id !== '.' && id !== '..';
}

function contains(values: unknown, value: string): boolean {
  return Array.isArray(values) && values.includes(value);
}

function without(entries: unknown, ...keys: string[]) {
  return Object.fromEntries(Object.entries(entries || {}).filter(([key]) => !keys.includes(key)));
}

function entry(entries: DocumentData | undefined, key: string) {
  return entries && Object.prototype.hasOwnProperty.call(entries, key) ? entries[key] : undefined;
}

function clearGrants(home: DocumentData, name: string, uid?: string) {
  const keys = uid ? [name, uid] : [name];
  return {
    automationEditors: FieldValue.arrayRemove(...keys),
    disabledMembers: FieldValue.arrayRemove(...keys),
    ...(uid ? { disabledUids: FieldValue.arrayRemove(uid) } : {}),
    memberRoles: without(home.memberRoles, ...keys),
    memberDevicePermissions: without(home.memberDevicePermissions, ...keys),
  };
}

export function sharedHomeConfig(actor: AuthenticatedUser, home: UserLookupResult) {
  // The projection only represents an actual member, including for accounts with an admin claim.
  const request = { user: { ...actor, role: 'user' as const } };
  if (!actor.accountId || home.data.uid === actor.uid || !checkUserPermission(request, home)) {
    throw new HomeError(403, 'Quyền truy cập nhà đã bị thu hồi hoặc tạm khóa.');
  }
  const data = home.data;
  const devices = (Array.isArray(data.devices) ? data.devices : []).filter((device: any) =>
    device && typeof device.id === 'string' && typeof device.room === 'string' && hasMemberDeviceAccess(request, home, device.id)
  ).map((device: any) => ({ id: device.id, room: device.room, name: String(device.name ?? device.id),
    pin: Number.isInteger(device.pin) ? device.pin : 0, icon: String(device.icon ?? 'light') }));
  const grants = data.memberDevicePermissions ?? {};
  const restricted = typeof grants !== 'object' || Array.isArray(grants) || [actor.uid, actor.accountId].some(key =>
    Object.prototype.hasOwnProperty.call(grants, key) && !(Array.isArray(grants[key]) && grants[key].includes('*')));
  const display = (key: string, fallback: string) => typeof data[key] === 'string' ? data[key] : fallback;
  return { userId: home.id, isSubHome: data.isSubHome === true, homeName: display('homeName', display('displayName', home.id)),
    role: data.memberRoles?.[actor.accountId] === 'co_owner' ? 'co_owner' : 'member',
    homeIcon: display('homeIcon', 'home'), homeType: display('homeType', 'townhouse'), homeColor: display('homeColor', '#0F766E'),
    homeRules: Array.isArray(data.homeRules) ? data.homeRules.filter((rule: unknown) => typeof rule === 'string') : [],
    macAddress: display('macAddress', ''), canEditAutomation: canEditAutomation(request, home),
    allowedDevices: restricted ? devices.map((device: {id: string}) => device.id) : null, devices };
}

/** Both sides of a relationship are committed together. The home is always addressed by exact ID. */
export async function changeMembership(db: Firestore, homeId: string, actorUid: string,
  action: unknown, target?: unknown, verifiedAccountId?: string) {
  if (!validHomeDocumentId(homeId) || typeof action !== 'string' ||
      !['invite', 'cancel', 'remove', 'accept', 'reject', 'leave'].includes(action)) {
    throw new HomeError(400, 'Thao tác hoặc mã nhà không hợp lệ.');
  }
  const ownerAction = ['invite', 'cancel', 'remove'].includes(action);
  if (ownerAction && !validHomeDocumentId(target)) throw new HomeError(400, 'Tên thành viên không hợp lệ.');

  const users = db.collection('users');
  await db.runTransaction(async tx => {
    const homeRef = users.doc(homeId);
    const home = (await tx.get(homeRef)).data();
    if (ownerAction && home?.uid !== actorUid) throw new HomeError(403, 'Chỉ chủ nhà có thể quản lý thành viên.');
    const name = ownerAction ? target : verifiedAccountId ??
      (await tx.get(db.collection('membership_identities').doc(actorUid))).data()?.username;
    if (!validHomeDocumentId(name) || name === homeId) throw new HomeError(400, 'Tài khoản hoặc ngôi nhà không hợp lệ.');
    const accountRef = users.doc(name);
    const account = (await tx.get(accountRef)).data();
    const uid = account?.uid;
    const primary = typeof uid === 'string' && uid.length > 0 && account?.isSubHome !== true;
    if (!ownerAction && (!primary || uid !== actorUid)) throw new HomeError(403, 'Không xác nhận được tài khoản thành viên.');
    if (action === 'invite' && !primary) throw new HomeError(404, 'Không tìm thấy tài khoản nhận lời mời.');
    if (home && home.uid === uid) throw new HomeError(400, 'Không thể tự chia sẻ nhà cho chính mình.');

    // Removing a stale shortcut or dismissing an invitation also works after deletion of its home.
    if (!home) {
      if (action !== 'leave' && action !== 'reject') throw new HomeError(404, 'Ngôi nhà không còn tồn tại.');
      tx.update(accountRef, { pendingInvitations: FieldValue.arrayRemove(homeId), sharedHomeIds: FieldValue.arrayRemove(homeId),
        ...(account?.ownerUsername === homeId ? { ownerUsername: FieldValue.delete() } : {}) });
      return;
    }
    const boundUid = entry(home.memberUids, name);
    const linked = contains(home.sharedWith, name) && boundUid === uid;
    const invitedUid = entry(home.invitedMemberUids, name);
    const pending = contains(home.sentInvitations, name) && contains(account?.pendingInvitations, homeId);
    const dropInvite = {
      sentInvitations: FieldValue.arrayRemove(name),
      invitedMemberUids: without(home.invitedMemberUids, name),
    };

    if (action === 'invite' || action === 'accept') {
      const parent = home.isSubHome === true ? home.ownerUsername : homeId;
      if (!validHomeDocumentId(parent)) throw new HomeError(409, 'Không xác định được tài khoản chủ nhà.');
      const [parentDoc, ownerDeletion, memberDeletion] = await tx.getAll(users.doc(parent),
        db.collection('delete_requests').doc(parent), db.collection('delete_requests').doc(name));
      if (parentDoc.data()?.uid !== home.uid || parentDoc.data()?.isSubHome === true || ownerDeletion.exists || memberDeletion.exists) {
        throw new HomeError(409, 'Tài khoản không còn hoạt động.');
      }
      // Older installations indexed some grants by UID and others by name in the same map.
      if (uid !== name && (contains(home.sharedWith, uid) || Object.values(home.memberUids || {}).includes(name))) {
        throw new HomeError(409, 'Tên thành viên trùng với định danh của một thành viên khác.');
      }
    }

    if (action === 'invite') {
      if (linked) throw new HomeError(409, 'Tài khoản này đã là thành viên của nhà.');
      if (contains(home.sharedWith, name) || boundUid) throw new HomeError(409, 'Hãy gỡ liên kết thành viên cũ trước khi mời lại.');
      if (!normalizeMacAddress(home.macAddress)) {
        throw new HomeError(409, 'Cần liên kết Hub trước khi mời thành viên.');
      }
      if (pending && invitedUid === uid) return;
      tx.update(homeRef, { sentInvitations: FieldValue.arrayUnion(name),
        invitedMemberUids: { ...home.invitedMemberUids, [name]: uid } });
      tx.update(accountRef, { pendingInvitations: FieldValue.arrayUnion(homeId) });
      tx.create(accountRef.collection('alerts').doc(), {
        type: 'new_invite', inviter: homeId, timestamp: FieldValue.serverTimestamp(),
      });
      return;
    }
    if (action === 'cancel' || action === 'reject') {
      tx.update(homeRef, dropInvite);
      if (primary) tx.update(accountRef, { pendingInvitations: FieldValue.arrayRemove(homeId) });
      return;
    }
    if (action === 'accept') {
      if (linked) return;
      // Historical invitations did not record a UID. The owner must reissue these once.
      if (!pending || invitedUid !== uid || (boundUid && boundUid !== uid)) {
        throw new HomeError(409, 'Lời mời đã hết hiệu lực. Vui lòng nhờ chủ nhà gửi lại.');
      }
      tx.update(homeRef, { ...dropInvite, ...clearGrants(home, name, uid),
        sharedWith: FieldValue.arrayUnion(name), sharedUids: FieldValue.arrayUnion(uid),
        memberUids: { ...home.memberUids, [name]: uid } });
      tx.update(accountRef, { pendingInvitations: FieldValue.arrayRemove(homeId), sharedHomeIds: FieldValue.arrayUnion(homeId),
        ownerUsername: homeId });
      return;
    }

    if (action === 'remove' || linked || (invitedUid === uid && !boundUid)) {
      const previousUid = typeof boundUid === 'string' ? boundUid : undefined;
      tx.update(homeRef, { ...dropInvite, ...clearGrants(home, name, previousUid),
        sharedWith: FieldValue.arrayRemove(name), memberUids: without(home.memberUids, name),
        ...(previousUid ? { sharedUids: FieldValue.arrayRemove(previousUid) } : {}) });
    }
    if (primary) tx.update(accountRef, { pendingInvitations: FieldValue.arrayRemove(homeId),
      sharedHomeIds: FieldValue.arrayRemove(homeId), ...(account?.ownerUsername === homeId ? { ownerUsername: FieldValue.delete() } : {}) });
  });
}

export async function deleteSubHome(db: Firestore, homeId: string, ownerUid: string) {
  if (!validHomeDocumentId(homeId)) throw new HomeError(400, 'Mã nhà không hợp lệ.');
  const homeRef = db.collection('users').doc(homeId);
  const retired = db.collection('home_tombstones').doc(homeId);
  await db.runTransaction(async tx => {
    const [snapshot, tombstone] = await tx.getAll(homeRef, retired);
    const home = snapshot.data();
    if (!home) {
      if (tombstone.get('ownerUid') === ownerUid && tombstone.get('kind') === 'subhome') return;
      throw new HomeError(404, 'Không tìm thấy nhà phụ.');
    }
    if (home.uid !== ownerUid || home.isSubHome !== true) throw new HomeError(403, 'Chỉ chủ sở hữu được xóa nhà phụ.');
    const primary = validHomeDocumentId(home.ownerUsername) ? await tx.get(db.collection('users').doc(home.ownerUsername)) : null;
    const bindings = await tx.get(db.collection('hub_bindings').where('homeId', '==', homeId));
    for (const doc of bindings.docs) if (doc.get('ownerUid') === ownerUid) tx.delete(doc.ref);
    if (primary?.get('uid') === ownerUid && primary.get('isSubHome') !== true) {
      tx.update(primary.ref, { subHomeIds: FieldValue.arrayRemove(homeId) });
    }
    tx.delete(db.collection('hub_enrollments').doc(homeId));
    tx.set(retired, { ownerUid, kind: 'subhome', deletedAt: FieldValue.serverTimestamp() });
    tx.delete(homeRef);
  });
  // The tombstone makes these cleanup operations safe to resume after a crash.
  for (const field of ['sharedHomeIds', 'pendingInvitations', 'ownerUsername']) {
    const query = db.collection('users').where(field, field === 'ownerUsername' ? '==' : 'array-contains', homeId);
    for (;;) {
      const remaining = await db.runTransaction(async tx => {
        const page = await tx.get(query.limit(100));
        for (const doc of page.docs) tx.update(doc.ref, {
          [field]: field === 'ownerUsername' ? FieldValue.delete() : FieldValue.arrayRemove(homeId),
        });
        return page.size === 100;
      });
      if (!remaining) break;
    }
  }
  await db.recursiveDelete(homeRef);
}
