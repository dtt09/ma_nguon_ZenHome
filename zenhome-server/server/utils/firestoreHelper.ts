import { db, FieldValue } from '../core/firebase';

export interface UserLookupResult {
  id: string;
  ref: any;
  data: any;
  updateTime?: FirebaseFirestore.Timestamp;
}

function result(doc: FirebaseFirestore.DocumentSnapshot): UserLookupResult {
  return { id: doc.id, ref: doc.ref, data: doc.data(), updateTime: doc.updateTime };
}

// Legacy primary profiles have no isSubHome field. Never select an arbitrary
// secondary home, or silently resolve an alias belonging to multiple profiles.
function uniquePrimary(snapshot: FirebaseFirestore.QuerySnapshot): UserLookupResult | null {
  const primary = snapshot.docs.filter(doc => doc.get('isSubHome') !== true && !!doc.get('uid'));
  return primary.length === 1 ? result(primary[0]) : null;
}

export async function primaryForUid(uid: string): Promise<UserLookupResult | null> {
  const identity = await db.collection('membership_identities').doc(uid).get();
  if (identity.exists) {
    const name = identity.get('username');
    if (typeof name !== 'string' || !name || name.includes('/')) return null;
    const profile = await db.collection('users').doc(name).get();
    return profile.exists && profile.get('uid') === uid && profile.get('isSubHome') !== true ? result(profile) : null;
  }
  return uniquePrimary(await db.collection('users').where('uid', '==', uid).get());
}

/** A document ID selects that exact home. An account alias selects its primary profile. */
export async function findUser(userId?: string): Promise<UserLookupResult | null> {
  if (typeof userId !== 'string') return null;
  const id = userId.trim();
  if (!id || id.includes('/') || id === '.' || id === '..' || Buffer.byteLength(id) > 1500) return null;
  const users = db.collection('users');
  for (const candidate of new Set([id, id.toLowerCase()])) {
    const doc = await users.doc(candidate).get();
    if (doc.exists) return result(doc);
  }
  if (id.includes('@')) return uniquePrimary(await users.where('email', '==', id).get());

  const byUid = await users.where('uid', '==', id).get();
  if (!byUid.empty) return uniquePrimary(byUid);
  if (!/^\+?\d+$/.test(id)) return null;
  const numbers = [id];
  if (id.startsWith('0')) numbers.push('+84' + id.slice(1));
  if (id.startsWith('+84')) numbers.push('0' + id.slice(3));
  return uniquePrimary(await users.where('phoneNumber', 'in', numbers).get());
}

export { db, FieldValue };
