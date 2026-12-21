// Run with FIRESTORE_EMULATOR_HOST pointing at a loopback Firestore emulator loaded with zenhome_app/firestore.rules.
const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
const { createRequire } = require('node:module');
const path = require('node:path');
const endpoint = process.env.FIRESTORE_EMULATOR_HOST;
if (!/^127\.0\.0\.1:\d+$/.test(endpoint || '')) throw new Error('Expected a loopback FIRESTORE_EMULATOR_HOST');
const appRequire = createRequire(path.resolve(__dirname, '../zenhome-web/package.json'));
const serverRequire = createRequire(path.resolve(__dirname, '../zenhome-server/package.json'));
serverRequire('tsx/cjs');
const { initializeApp, deleteApp } = appRequire('firebase/app');
const { getFirestore, connectFirestoreEmulator, doc, getDoc, setDoc, updateDoc, deleteDoc,
  writeBatch, arrayUnion, terminate, setLogLevel } = appRequire('firebase/firestore');
const adminApp = serverRequire('firebase-admin/app');
const projectId = 'demo-zenhome-review';
const admin = adminApp.initializeApp({ projectId });
const db = serverRequire('firebase-admin/firestore').getFirestore(admin);
const { changeMembership, deleteSubHome, sharedHomeConfig } = serverRequire('./server/core/homeMembership.ts');

const run = randomUUID(), primary = 'owner-' + run, secondary = 'home_' + run, name = 'member-' + run;
const ownerUid = 'o-' + run, uid = 'u-' + run;
const clients = [];
function client(uid) {
  const app = initializeApp({ projectId }, uid);
  const db = getFirestore(app);
  connectFirestoreEmulator(db, '127.0.0.1', Number(endpoint.split(':')[1]), { mockUserToken: { sub: uid } });
  clients.push({ app, db });
  return db;
}
const owner = client(ownerUid), member = client(uid);
const profile = (db, id) => doc(db, 'users', id);
const denied = operation => assert.rejects(operation, error => error.code === 'permission-denied');
const rejected = (operation, status) => assert.rejects(operation, error => error.status === status);
async function register(client, uid, name) {
  const batch = writeBatch(client);
  batch.set(profile(client, name), { uid });
  batch.set(doc(client, 'membership_identities', uid), { username: name });
  await batch.commit();
}
async function test() {
  setLogLevel('silent');
  await register(owner, ownerUid, primary);
  await register(member, uid, name);
  const data = {uid: ownerUid, isSubHome: true, ownerUsername: primary, macAddress: ''};
  const ownedHome = profile(owner, secondary), account = profile(owner, primary);
  const homeRef = db.collection('users').doc(secondary);
  const memberRef = db.collection('users').doc(name);
  const ownerAction = (action) => changeMembership(db, secondary, ownerUid, action, name);
  const memberAction = (action) => changeMembership(db, secondary, uid, action);
  const view = async () => sharedHomeConfig({ uid, accountId: name, role: 'user' },
    { id: secondary, ref: homeRef, data: (await homeRef.get()).data() });
  const create = () => {
    const b = writeBatch(owner);
    b.set(ownedHome, data);
    b.update(account, {subHomeIds: arrayUnion(secondary)});
    return b.commit();
  };
  await denied(setDoc(ownedHome, data));
  await denied(create());
  const seed = db.batch();
  seed.create(homeRef, data);
  seed.update(db.collection('users').doc(primary), {subHomeIds: [secondary]});
  await seed.commit();
  await denied(updateDoc(ownedHome, {isSubHome: false}));
  await denied(updateDoc(ownedHome, {macAddress: '001122334455'}));
  await denied(updateDoc(ownedHome, {hubBindingId: 'client'}));
  await denied(setDoc(doc(owner, 'delete_requests', secondary), {uid: ownerUid}));
  await denied(deleteDoc(ownedHome));
  await denied(setDoc(profile(owner, 'alias-' + run), {uid: ownerUid}));
  await homeRef.update({macAddress: '00:11:22:33:44:55', email: 'private@example.invalid',
    devices: [{id:'lamp',room:'room1'}, {id:'fan', room:'room2'}]});

  await rejected(memberAction('accept'), 409);
  await Promise.all([ownerAction('invite'), ownerAction('invite')]);
  assert.equal((await memberRef.collection('alerts').get()).size, 1);
  await ownerAction('cancel');
  await rejected(memberAction('accept'), 409);
  await ownerAction('invite');
  await memberAction('reject');
  await rejected(memberAction('accept'), 409);
  await ownerAction('invite');
  await Promise.all([memberAction('accept'), memberAction('accept')]);
  assert.deepEqual((await memberRef.get()).get('sharedHomeIds'), [secondary]);
  assert.equal((await view()).role, 'member');
  await denied(getDoc(profile(member, secondary)));
  await denied(updateDoc(ownedHome, {sharedWith: []}));
  const credential = doc(owner, 'users', secondary, 'private', 'credentials');
  await setDoc(credential, {ownerUid, mqttPass: 'demo-only'});
  await denied(getDoc(doc(member, 'users', secondary, 'private', 'credentials')));
  await denied(getDoc(doc(member, 'users', secondary, 'alerts', 'private')));
  await denied(updateDoc(profile(member, secondary), {automationEditors:arrayUnion(name)}));
  await updateDoc(ownedHome, { memberRoles: {[name]:'co_owner'}, memberDevicePermissions: {[name]:['lamp']} });
  const projection = await view();
  assert.equal(projection.role, 'co_owner');
  assert.equal(projection.canEditAutomation, true);
  assert.deepEqual(projection.allowedDevices, ['lamp']);
  assert.deepEqual(projection.devices.map(d => d.id), ['lamp']);
  assert.equal(projection.email, undefined);
  await denied(setDoc(doc(member, 'users', secondary, 'scenes', 's'), {enabled:true}));
  await updateDoc(ownedHome, { disabledUids: [uid] });
  await rejected(view(), 403);
  await memberAction('leave');
  assert.deepEqual((await memberRef.get()).get('sharedHomeIds'), []);
  await ownerAction('invite');
  await memberAction('accept');
  assert.equal((await view()).role, 'member');
  await ownerAction('remove');
  assert.deepEqual((await memberRef.get()).get('sharedHomeIds'), []);
  await rejected(view(), 403);
  await ownerAction('invite');
  await memberAction('accept');
  await rejected(deleteSubHome(db, secondary, uid), 403);
  await rejected(deleteSubHome(db, primary, ownerUid), 403);
  await deleteSubHome(db, secondary, ownerUid);
  await deleteSubHome(db, secondary, ownerUid);
  assert.equal((await homeRef.get()).exists, false);
  assert.equal((await homeRef.collection('private').doc('credentials').get()).exists, false);
  assert.deepEqual((await memberRef.get()).get('sharedHomeIds'), []);
  assert.deepEqual((await getDoc(account)).get('subHomeIds'), []);
  await denied(create());
  console.log('Passed Firestore home creation, concurrent invitations, UID membership, shared projection, suspension, removal, deletion and retry checks.');
}
test().finally(async () => {
  for (const {app, db} of clients) { await terminate(db); await deleteApp(app); }
  await adminApp.deleteApp(admin);
}).catch(error => { console.error(error); process.exitCode = 1; });
