import { hasMemberDeviceAccess, checkUserPermission, normalizeMacAddress } from './accessPolicy';
import { createHash } from 'node:crypto';
import { FieldPath } from 'firebase-admin/firestore';
import { sendHubCommand } from './hubCommand';
import { processAccountDeletion } from './accountDeletion';
import { db, getAuth, FieldValue } from './firebase';
import { client } from './mqtt';
import { state } from './state';
import { createSessionJournal, sessionHealth } from './sessionJournal';
import { adminActivity } from '../middlewares/adminActivity';
import { processAlert } from './notifications';
import { deleteScheduleFromFirebase } from './schedules';

const lastSyncedMembersHash: Record<string, string> = {};

function syncUserMembersToEsp32(userId: string, userData: any) {
    if (!userData) return;
    const isOwner = (!userData.role || userData.role === 'owner');
    if (!isOwner) return;

    const mac = normalizeMacAddress(userData.macAddress);
    if (!mac || !userData.uid) return;
    const home = { id: userId, data: userData, ref: null };
    const devices: any[] = Array.isArray(userData.devices) ? userData.devices : [];
    const membersList = [];
    for (const accountId of Array.isArray(userData.sharedWith) ? userData.sharedWith : []) {
        const uid = userData.memberUids?.[accountId];
        if (typeof accountId !== 'string' || typeof uid !== 'string' || !uid || uid === userData.uid) continue;
        const req = { user: { accountId, uid, role: 'user' as const } };
        if (!checkUserPermission(req, home)) continue;
        const allowed = devices.filter(d => typeof d?.id === 'string' && hasMemberDeviceAccess(req, home, d.id)).map(d => d.id);
        // Old firmware interprets an empty list as global access. Omit the member entirely.
        if (allowed.length) membersList.push({ user: accountId, role: 'member', disabled: false, allowed });
    }

    // Fingerprint phân quyền thành viên để chống phát sóng MQTT liên tục gây hao mòn Flash ESP32
    const membersFingerprint = JSON.stringify({
        mac, binding: userData.hubBindingId ?? null, owner: userId,
        members: membersList,
        disabled: Array.isArray(userData.disabledMembers) ? userData.disabledMembers : []
    });

    if (lastSyncedMembersHash[userId] === membersFingerprint) {
        return;
    }
    lastSyncedMembersHash[userId] = membersFingerprint;

    const payload = JSON.stringify({
        owner: userId,
        members: membersList,
        disabled: Array.isArray(userData.disabledMembers) ? userData.disabledMembers : [],
        timestamp: Math.floor(Date.now() / 1000)
    });

    void sendHubCommand(userId, 'members', JSON.parse(payload), userData).then(sent => {
        if (!sent) delete lastSyncedMembersHash[userId];
    }).catch(() => { delete lastSyncedMembersHash[userId]; });

}

function validUserName(name: unknown): name is string {
    return typeof name === 'string' && !!name && !name.includes('/') && name !== '.' && name !== '..';
}

async function cleanDeletedMemberships(username: string, data: FirebaseFirestore.DocumentData) {
    const uid = data.uid;
    if (typeof uid !== 'string' || !uid) return;
    const removedRef = db.collection('users').doc(username);
    const credentialsRef = removedRef.collection('private').doc('credentials');
    await db.runTransaction(async tx => {
        const [home, privateDoc] = await tx.getAll(removedRef, credentialsRef);
        if (home.exists && home.get('uid') === uid) return;
        if (privateDoc.exists && (privateDoc.get('ownerUid') === uid ||
            (!home.exists && privateDoc.get('ownerUid') == null))) tx.delete(credentialsRef);
    });

    // A name on the deleted profile is only a candidate. Verify the reciprocal
    // link and UIDs inside each transaction before editing another account.
    const grants = data.memberUids;
    for (const member of Array.isArray(data.sharedWith) ? data.sharedWith : []) {
        if (!validUserName(member) || member === username || typeof grants?.[member] !== 'string') continue;
        await db.runTransaction(async tx => {
            const ref = db.collection('users').doc(member);
            const [home, linked] = await tx.getAll(removedRef, ref);
            if (home.exists || !linked.exists || linked.get('uid') !== grants[member]) return;
            const current = linked.data()!;
            if (current.ownerUsername !== username && !current.sharedHomeIds?.includes(username)) return;
            const changes: FirebaseFirestore.UpdateData<FirebaseFirestore.DocumentData> = { sharedHomeIds: FieldValue.arrayRemove(username) };
            if (current.ownerUsername === username) {
                changes.ownerUsername = FieldValue.delete();
                changes.ownerEmail = FieldValue.delete();
            }
            tx.update(ref, changes);
        });
    }
    const homes = new Set([data.ownerUsername, ...(Array.isArray(data.sharedHomeIds) ? data.sharedHomeIds : [])]);
    for (const name of homes) {
        if (!validUserName(name) || name === username) continue;
        await db.runTransaction(async tx => {
            const ref = db.collection('users').doc(name);
            const [current, home] = await tx.getAll(removedRef, ref);
            if (current.exists && current.get('uid') === uid) return;
            if (!home.exists || home.data()?.memberUids?.[username] !== uid) return;
            tx.update(ref, 'sharedWith', FieldValue.arrayRemove(username), 'sharedUids', FieldValue.arrayRemove(uid),
                'disabledUids', FieldValue.arrayRemove(uid), 'disabledMembers', FieldValue.arrayRemove(username),
                'automationEditors', FieldValue.arrayRemove(username), new FieldPath('memberUids', username), FieldValue.delete(),
                new FieldPath('memberDevicePermissions', username), FieldValue.delete(), new FieldPath('memberRoles', username), FieldValue.delete());
        });
    }
}

export function startListeningToAlerts() {
    console.log(`[FIREBASE] 🛡️ Đang khởi chạy trình lắng nghe Cảnh báo bảo mật tập trung (collectionGroup)...`);

    // 1. Luồng tập trung duy nhất cho toàn bộ alerts bằng collectionGroup (Tối ưu kết nối & chi phí)
    const alertsStartTime = new Date();
    db.collectionGroup('alerts')
        .where('timestamp', '>', alertsStartTime)
        .onSnapshot(alertsSnap => {
            alertsSnap.docChanges().forEach(alertChange => {
                if (alertChange.type === 'added') {
                    const userEmail = alertChange.doc.ref.parent.parent?.id;
                    if (userEmail) {
                        processAlert(alertChange.doc.data(), userEmail, userEmail);
                    }
                }
            });
        }, err => {
            console.error(`[FIREBASE ERROR] ❌ Lỗi lắng nghe collectionGroup alerts:`, err);
        });

    // 2. Lắng nghe thay đổi tài khoản users
    const journal = createSessionJournal(db, adminActivity.record, process.env.JWT_ADMIN_SECRET?.trim() || '');
    db.collection('users').onSnapshot(snapshot => {
        try { journal.profiles(snapshot); } catch { sessionHealth.state = 'unavailable'; }
        snapshot.docChanges().forEach(async change => {
            const userEmail = change.doc.id;
            const userId = userEmail;

            if (change.type === 'added' || change.type === 'modified') {
                syncUserMembersToEsp32(userId, change.doc.data());
            }
            else if (change.type === 'removed') {
                delete lastSyncedMembersHash[userId];

                // Xử lý khi user xóa tài khoản
                const userData = change.doc.data();
                if (!userData?.uid) return;
                try {
                    await cleanDeletedMemberships(userId, userData);
                    if ((await change.doc.ref.get()).exists) return;
                } catch (err) {
                    console.error('[BACKEND] Failed to clean deleted membership', err);
                    return;
                }
                const isOwner = userData ? (!userData.role || userData.role === 'owner') : true;

                if (isOwner) {
                    const subcollections = ['history', 'sessions', 'alerts', 'timers', 'scenes', 'schedules'];
                    for (const sub of subcollections) {
                        try {
                            let subSnap = await db.collection('users').doc(userId).collection(sub).limit(400).get();
                            let totalDeleted = 0;
                            while (!subSnap.empty) {
                                const batch = db.batch();
                                subSnap.docs.forEach(doc => batch.delete(doc.ref));
                                await batch.commit();
                                totalDeleted += subSnap.docs.length;
                                subSnap = await db.collection('users').doc(userId).collection(sub).limit(400).get();
                            }
                            if (totalDeleted > 0) {
                                console.log(`[BACKEND] ✅ Đã xóa ${totalDeleted} bản ghi trong subcollection '${sub}' của user ${userId}`);
                            }
                        } catch (err) {
                            console.error(`[BACKEND ERROR] ❌ Lỗi xóa subcollection ${sub}:`, err);
                        }
                    }

                    // Dọn dẹp schedules trong RAM & server_schedules
                    let schedCount = 0;
                    Object.keys(state.activeSchedules || {}).forEach(schedKey => {
                        if (state.activeSchedules[schedKey]?.baseTopic?.split('/')[0] === userId) {
                            delete state.activeSchedules[schedKey];
                            void deleteScheduleFromFirebase(schedKey).catch(() => console.error('[FIREBASE] Schedule cleanup failed'));
                            schedCount++;
                        }
                    });
                    if (schedCount > 0) {
                        console.log(`[BACKEND] ✅ Đã dọn dẹp ${schedCount} lịch trình của user ${userId}`);
                    }

                    // Dọn dẹp timers trong RAM
                    let timerCount = 0;
                    Object.keys(state.activeTimers || {}).forEach(timerKey => {
                        if (timerKey.startsWith(`${userId}/`)) {
                            clearTimeout(state.activeTimers[timerKey]);
                            delete state.activeTimers[timerKey];
                            timerCount++;
                        }
                    });
                    if (timerCount > 0) {
                        console.log(`[BACKEND] ✅ Đã dọn dẹp ${timerCount} bộ hẹn giờ (timer) khỏi RAM của user ${userId}`);
                    }

                    // Dọn dẹp sạch cache trạng thái thiết bị trong Server Backup (Chống Ghost Data)
                    try {
                        const { removeUserDeviceBackup } = await import('./deviceStateBackup');
                        removeUserDeviceBackup(userId);
                    } catch (e) {}

                    (async () => {
                        try {
                            const snap = await db.collection('server_timers').get();
                            const timerDocs = snap.docs.filter(doc => doc.get('baseTopic')?.split('/')[0] === userId);
                            let count = 0;
                            const batch = db.batch();
                            timerDocs.forEach(doc => {
                                batch.delete(doc.ref);
                                count++;
                            });
                            await batch.commit();
                            if (count > 0) console.log(`[BACKEND] ✅ Đã xóa ${count} timer ngầm (server_timers) của user ${userId}`);
                        } catch (e) {}
                    })();

                }
            }
        });
    }, err => {
        journal.close();
        console.error('[FIREBASE ERROR] ❌ Lỗi lắng nghe danh sách users:', err);
    });
}

export function startListeningToDeleteRequests() {
    console.log(`[FIREBASE] 🗑️ Đang khởi chạy trình lắng nghe lệnh xóa tài khoản...`);
    db.collection('delete_requests').onSnapshot(snapshot => {
        snapshot.docChanges().forEach(async change => {
            if (change.type === 'added') {
                try {
                    await processAccountDeletion(db, getAuth(), change.doc);
                } catch (error) {
                    console.error('[BACKEND] Account deletion remains pending:', change.doc.id, error);
                }
            }
        });
    }, err => {
        console.error('[FIREBASE ERROR] ❌ Lỗi lắng nghe delete_requests:', err);
    });
}

export function startListeningToUnlinkRequests() {
    console.log(`[FIREBASE] 🔓 Đang khởi chạy trình lắng nghe Lệnh hủy liên kết (Free Email/Phone)...`);
    db.collection('unlink_requests').onSnapshot(snapshot => {
        snapshot.docChanges().forEach(async change => {
            if (change.type === 'added') {
                const data = change.doc.data();
                const docId = change.doc.id;
                const uid = data.uid;
                const fallbackEmail = data.fallbackEmail;
                
                console.log(`[BACKEND] 🔓 Nhận lệnh giải phóng định danh cho UID: ${uid}`);
                
                try {
                    if (typeof uid !== 'string' || !uid || docId !== uid || typeof fallbackEmail !== 'string') {
                        await change.doc.ref.delete();
                        return;
                    }
                    const account = await getAuth().getUser(uid);
                    const phoneAlias = /^\+[1-9]\d{6,14}$/.test(account.phoneNumber || '')
                        ? account.phoneNumber!.slice(1) + '@zenhome.local' : null;
                    // Older clients use a five-character UID prefix when no phone is linked.
                    // Keep recognizing that request while assigning a per-UID address.
                    const ghostAlias = 'ghost_' + createHash('sha256').update(uid).digest('hex').slice(0, 40) + '@zenhome.local';
                    const legacyGhost = 'ghost_' + uid.slice(0, 5) + '@zenhome.local';
                    const expected = phoneAlias ?? ghostAlias;
                    if (fallbackEmail === expected || (!phoneAlias && fallbackEmail === legacyGhost)) {
                        if (account.email !== expected) {
                            await getAuth().updateUser(uid, { email: expected, emailVerified: false });
                        }
                    }
                    await change.doc.ref.delete();
                } catch (err) {
                    console.error(`[BACKEND ERROR] ❌ Lỗi khi xử lý lệnh giải phóng cho ${uid}:`, err);
                    await change.doc.ref.delete();
                }
            }
        });
    }, err => {
        console.error('[FIREBASE ERROR] ❌ Lỗi lắng nghe unlink_requests:', err);
    });
}
