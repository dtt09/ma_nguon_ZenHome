import { FieldValue, type Firestore } from 'firebase-admin/firestore';
import { normalizeMacAddress } from './accessPolicy';
import { HomeError } from './homeMembership';

export async function createSubHome(db: Firestore, primaryId: string, uid: string, input: Record<string, unknown>) {
  const { homeId, homeName, homeType = 'townhouse', homeIcon = 'home', homeColor = '#0F766E', homeRules = [] } = input;
  if (!/^[\w@.-]{1,128}$/.test(primaryId) || typeof homeId !== 'string' || !/^home_[a-zA-Z0-9]{20}$/.test(homeId) ||
      typeof homeName !== 'string' || !homeName.trim() || [...homeName.trim()].length > 80 ||
      typeof homeIcon !== 'string' || !/^[\w-]{1,64}$/.test(homeIcon) ||
      typeof homeType !== 'string' || !/^[\w-]{1,64}$/.test(homeType) ||
      typeof homeColor !== 'string' || !/^#[\da-fA-F]{6}$/.test(homeColor) ||
      !Array.isArray(homeRules) || homeRules.length > 64 ||
      !homeRules.every(value => typeof value === 'string' && value.length <= 500)) {
    throw new HomeError(400, 'Thông tin ngôi nhà không hợp lệ.');
  }
  const users = db.collection('users');
  const primary = users.doc(primaryId);
  const ref = users.doc(homeId);
  return db.runTransaction(async tx => {
    const [parent, current, retired, deleting] = await tx.getAll(primary, ref,
      db.collection('home_tombstones').doc(homeId), db.collection('delete_requests').doc(primaryId));
    if (parent.get('uid') !== uid || parent.get('isSubHome') === true) throw new HomeError(403, 'Chỉ tài khoản chính được tạo nhà.');
    if (deleting.exists || retired.exists) throw new HomeError(409, 'Tài khoản hoặc mã nhà đã được yêu cầu xóa.');
    if (current.exists) {
      if (current.get('uid') === uid && current.get('ownerUsername') === primaryId && current.get('isSubHome') === true) return false;
      throw new HomeError(409, 'Mã ngôi nhà đã được sử dụng.');
    }
    // Reading the owned homes and writing the same primary serializes competing creates.
    const owned = await tx.get(users.where('uid', '==', uid));
    if (owned.docs.some(doc => doc.id !== primaryId && doc.get('isSubHome') !== true)) {
      throw new HomeError(409, 'Có nhiều hồ sơ chính. Cần đối chiếu trước khi tạo nhà.');
    }
    if (owned.docs.some(doc => !normalizeMacAddress(doc.get('macAddress')))) {
      throw new HomeError(409, 'Hãy ghép Hub cho ngôi nhà đang chờ trước khi tạo thêm nhà.');
    }
    tx.create(ref, { uid, ownerUsername: primaryId, isSubHome: true, role: 'owner',
      displayName: homeName.trim(), homeName: homeName.trim(), homeType, homeIcon, homeColor, homeRules,
      devices: [], macAddress: '', createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp() });
    tx.update(primary, { subHomeIds: FieldValue.arrayUnion(homeId) });
    return true;
  });
}
