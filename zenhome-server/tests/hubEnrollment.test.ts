import test from 'node:test';
import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import { initializeApp, deleteApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { issueEnrollmentTicket, verifyHubEnrollment } from '../server/core/hubEnrollment';
import { revokeHubBinding } from '../server/core/hubBinding';

const localEmulator = /^127\.0\.0\.1:\d+$/.test(process.env.FIRESTORE_EMULATOR_HOST || '');

test('simultaneous enrollment, renewal and transfer preserve a single current binding', { skip: !localEmulator }, async () => {
  const app = initializeApp({ projectId: 'demo-zenhome-review' }, randomUUID());
  const db = getFirestore(app);
  const mac = randomBytes(6).toString('hex').toUpperCase();
  const binding = db.collection('hub_bindings').doc(mac);
  const homes = [0, 1].map(() => db.collection('users').doc(randomUUID()));
  const tickets = homes.map(home => db.collection('hub_enrollments').doc(home.id));
  const digests = homes.map(() => randomBytes(32).toString('hex'));
  try {
    for (const [i, home] of homes.entries()) {
      await home.create({ uid: home.id });
      assert.equal(await issueEnrollmentTicket(db, home.id, home.id, digests[i]), 200);
    }
    const claim = (i: number, digest: string) => verifyHubEnrollment(db, homes[i].id, mac, digest);
    const results = await Promise.all(digests.map((digest, i) => claim(i, digest)));
    assert.equal(results.filter(Boolean).length, 1);
    const winner = results.indexOf(true), other = 1 - winner;
    const home = homes[winner];
    assert.equal((await binding.get()).get('homeId'), home.id);
    assert.ok(await claim(winner, digests[winner]));
    assert.equal(await claim(other, digests[other]), false);
    const first = (await home.get()).data()!;
    const renewals = [0, 1].map(() => randomBytes(32).toString('hex'));
    await Promise.all(renewals.map(digest => issueEnrollmentTicket(db, home.id, home.id, digest)));
    const renewed = await Promise.all(renewals.map(digest => claim(winner, digest)));
    assert.equal(renewed.filter(Boolean).length, 1);
    assert.equal(await claim(winner, digests[winner]), false);
    assert.equal(await revokeHubBinding(db, home.id, first), false);
    assert.ok(await revokeHubBinding(db, home.id, (await home.get()).data()!));
    assert.ok(await claim(other, digests[other]));
    assert.equal((await binding.get()).get('homeId'), homes[other].id);

    // An existing home/binding pair with neither generation field keeps its original credentials.
    const legacy = db.batch();
    legacy.set(homes[other], { uid: homes[other].id, macAddress: mac });
    legacy.set(binding, { homeId: homes[other].id, ownerUid: homes[other].id, digest: digests[other] });
    await legacy.commit();
    assert.ok(await claim(other, digests[other]));
    assert.ok(await revokeHubBinding(db, homes[other].id, (await homes[other].get()).data()!));
    await issueEnrollmentTicket(db, home.id, home.id, digests[winner]);
    await home.delete();
    await home.create({uid: home.id});
    assert.equal(await claim(winner, digests[winner]), false);
  } finally {
    const cleanup = db.batch();
    for (const ref of [...homes, ...tickets, binding]) cleanup.delete(ref);
    await cleanup.commit();
    await db.terminate();
    await deleteApp(app);
  }
});
