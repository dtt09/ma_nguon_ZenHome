import { randomUUID } from 'node:crypto';
import type { Firestore } from 'firebase-admin/firestore';
import { normalizeMacAddress } from './accessPolicy';
import { pendingEnrollmentTickets } from './enrollmentTicket';
import { matchesHubBinding } from './hubIdentity';

export function isHomeId(id: string): boolean {
  return /^[A-Za-z0-9_@.-]{1,128}$/.test(id) && id !== '.' && id !== '..';
}

export function macVariants(mac: string): string[] {
  const bytes = mac.match(/../g)!;
  return [...new Set([mac, bytes.join(':'), bytes.join('-')].flatMap(v => [v, v.toLowerCase()]))];
}

export async function issueEnrollmentTicket(db: Firestore, homeId: string, ownerUid: string, digest: string) {
  return db.runTransaction(async tx => {
    const ref = db.collection('hub_enrollments').doc(homeId);
    const [home, enrollment] = await tx.getAll(db.collection('users').doc(homeId), ref);
    if (home.data()?.uid !== ownerUid) return 403;
    const now = Date.now();
    const current = enrollment.data();
    const tickets = current?.homeCreatedAt && !home.createTime?.isEqual(current.homeCreatedAt)
      ? [] : pendingEnrollmentTickets(current, ownerUid, now);
    if (tickets.length >= 8) return 409;
    tickets.push({ digest, ownerUid, expiresAt: now + 15 * 60_000 });
    tx.set(ref, { homeCreatedAt: home.createTime, tickets });
    return 200;
  });
}

export async function verifyHubEnrollment(db: Firestore, homeId: string, mac: string, digest: string) {
  return db.runTransaction(async tx => {
    const homeRef = db.collection('users').doc(homeId);
    const bindingRef = db.collection('hub_bindings').doc(mac);
    const enrollmentRef = db.collection('hub_enrollments').doc(homeId);
    const [home, binding, enrollment] = await tx.getAll(homeRef, bindingRef, enrollmentRef);
    const ownerUid = home.data()?.uid;
    if (!home.exists || !ownerUid) return false;
    const linkedMac = normalizeMacAddress(home.data()?.macAddress);
    if (linkedMac && linkedMac !== mac) return false;
    const currentBinding = binding.data();
    if (matchesHubBinding(homeId, home.data()!, mac, currentBinding) && currentBinding?.digest === digest) return true;
    const record = enrollment.data();
    if (record?.homeCreatedAt && !home.createTime?.isEqual(record.homeCreatedAt)) return false;
    if (!pendingEnrollmentTickets(record, ownerUid, Date.now()).some(ticket => ticket.digest === digest)) return false;
    if (currentBinding && currentBinding.homeId !== homeId) {
      if (typeof currentBinding.homeId !== 'string' || !isHomeId(currentBinding.homeId)) return false;
      const previous = await tx.get(db.collection('users').doc(currentBinding.homeId));
      if (previous.exists && previous.get('uid') === currentBinding.ownerUid && normalizeMacAddress(previous.get('macAddress')) === mac) return false;
    }
    const variants = macVariants(mac);
    const previouslyLinked = await tx.get(db.collection('users').where('macAddress', 'in', variants));
    if (previouslyLinked.docs.some(doc => doc.id !== homeId)) return false;
    const hubBindingId = randomUUID();
    tx.set(bindingRef, { homeId, ownerUid, digest, hubBindingId });
    tx.delete(enrollmentRef);
    tx.update(homeRef, { macAddress: mac.match(/../g)!.join(':'), hubBindingId });
    return true;
  });
}
