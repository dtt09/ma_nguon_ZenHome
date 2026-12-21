import { initializeApp } from 'firebase-admin/app';
import { FieldPath, FieldValue, getFirestore } from 'firebase-admin/firestore';

// Use Application Default Credentials for the explicitly named project.
const projectId = process.argv.find(arg => arg.startsWith('--project='))?.slice(10);
if (!projectId) throw new Error('Pass --project=PROJECT_ID. Add --apply to commit the changes.');
const apply = process.argv.includes('--apply');
const db = getFirestore(initializeApp({ projectId }));
const users = db.collection('users');
const privateFields = ['adminPass', 'mqttPass'];
let moved = 0, bound = 0, review = 0;

async function migrateHome(id: string) {
    const home = users.doc(id);
    const members = await db.runTransaction(async tx => {
        const snapshot = await tx.get(home);
        const data = snapshot.data();
        if (!data) return { result: 'skipped', names: [] };
        if (!data.uid) return { result: 'review', names: [] };
        const names = Array.isArray(data.sharedWith) ? [...new Set<string>(data.sharedWith.filter((n: unknown) => typeof n === 'string'))] : [];
        const keys = privateFields.filter(key => Object.hasOwn(data, key));
        if (!keys.length) return { result: 'skipped', names };
        const privateRef = home.collection('private').doc('credentials');
        const current = (await tx.get(privateRef)).data();
        if (current && current.ownerUid !== data.uid) return { result: 'review', names };
        if (apply) {
            const values: Record<string, unknown> = { ownerUid: data.uid };
            for (const key of keys) {
                if (!current || !Object.hasOwn(current, key)) values[key] = data[key];
            }
            tx.set(privateRef, values, { merge: true });
            tx.update(home, Object.fromEntries(keys.map(key => [key, FieldValue.delete()])));
        }
        return { result: 'moved', names };
    });
    if (members.result === 'moved') moved++;
    if (members.result === 'review') { review++; console.warn('Review credential ownership for', id); }
    for (const name of members.names) {
        if (!name || name.includes('/')) { review++; continue; }
        const result = await db.runTransaction(async tx => {
            const account = users.doc(name);
            const [currentHome, currentAccount] = await tx.getAll(home, account);
            const data = currentHome.data();
            const person = currentAccount.data();
            if (!data?.sharedWith?.includes(name)) return 'skipped';
            const uid = person?.uid;
            if (typeof uid !== 'string' || !uid || uid === data.uid || person?.isSubHome === true ||
                !Array.isArray(data.sharedUids) || !data.sharedUids.includes(uid) ||
                (data.memberUids?.[name] && data.memberUids[name] !== uid)) return 'review';
            const identity = await tx.get(db.collection('membership_identities').doc(uid));
            if (identity.exists && identity.get('username') !== name) return 'review';
            if (!identity.exists) {
                const profiles = await tx.get(users.where('uid', '==', uid));
                const primary = profiles.docs.filter(doc => doc.get('isSubHome') !== true);
                if (primary.length !== 1 || primary[0].id !== name) return 'review';
                if (apply) tx.create(identity.ref, {username: name});
            }
            if (data.memberUids?.[name] === uid && person.sharedHomeIds?.includes(id)) return identity.exists ? 'skipped' : 'bound';
            if (apply) {
                tx.update(home, new FieldPath('memberUids', name), uid);
                tx.update(account, {sharedHomeIds: FieldValue.arrayUnion(id)});
            }
            return 'bound';
        });
        if (result === 'bound') bound++;
        if (result === 'review') { review++; console.warn('Review legacy membership', id, name); }
    }
}

let lastId: string | undefined;
for (;;) {
    const query = users.orderBy(FieldPath.documentId()).limit(100);
    const page = await (lastId ? query.startAfter(lastId) : query).get();
    if (page.empty) break;
    for (const snapshot of page.docs) await migrateHome(snapshot.id);
    lastId = page.docs[page.docs.length - 1].id;
}
console.log({ projectId, apply, credentialDocuments: moved, membershipLinks: bound, review });
if (review > 0) process.exitCode = 2;
