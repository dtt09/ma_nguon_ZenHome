import { FieldValue, type Firestore } from 'firebase-admin/firestore';
import { normalizeMacAddress } from './accessPolicy';
import { matchesHubBinding } from './hubIdentity';

// Delete only a binding still owned by this account. A transaction prevents
// a delayed unlink from revoking another home's later enrollment.
export async function revokeHubBinding(db: Firestore, homeId: string, expected: FirebaseFirestore.DocumentData, clearDevices = false) {
  return db.runTransaction(async (tx: FirebaseFirestore.Transaction) => {
    const homeRef = db.collection('users').doc(homeId);
    const home = await tx.get(homeRef);
    const data = home.data();
    const mac = normalizeMacAddress(data?.macAddress);
    if (!data || !expected.uid || data.uid !== expected.uid || mac !== normalizeMacAddress(expected.macAddress) ||
        data.hubBindingId !== expected.hubBindingId) return false;
    if (mac) {
      const ref = db.collection('hub_bindings').doc(mac);
      const binding = await tx.get(ref);
      if (matchesHubBinding(homeId, data, mac, binding.data())) tx.delete(ref);
    }
    tx.delete(db.collection('hub_enrollments').doc(homeId));
    tx.update(homeRef, { macAddress: FieldValue.delete(), hubBindingId: FieldValue.delete(), ...(clearDevices ? { devices: [] } : {}) });
    return true;
  });
}
