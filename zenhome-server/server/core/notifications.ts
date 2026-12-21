import { db, FieldValue, getMessaging } from './firebase';
import { state } from './state';
import { deleteScheduleFromFirebase } from './schedules';
import { checkUserPermission, hasMemberDeviceAccess } from './accessPolicy';

// ==========================================
// HÀM GỬI PUSH THEO TOKEN THAY VÌ TOPIC
// ==========================================
export async function sendPushToUserTokens(
    userId: string,
    messageContentVi: { title: string; body: string },
    messageContentEn: { title: string; body: string },
    isEn: boolean = false,
    trustedOnly: boolean = false,
    category: string = 'other',
    homeId: string | null = null,
    audience: 'home' | 'account' = 'home',
    deviceId?: string,
) {
    try {
        const actualHomeId = homeId || userId;
        const userDoc = await db.collection('users').doc(userId).get();
        if (!userDoc.exists) return;

        const userData = userDoc.data() || {};
        const ownerAccount = userData.isSubHome === true ? userData.ownerUsername : userId;
        const members = audience === 'home' && Array.isArray(userData.sharedWith) ? userData.sharedWith : [];
        const targetUsernames = new Set([ownerAccount, ...members]);

        const tokensVi: string[] = [];
        const tokensEn: string[] = [];
        const tokenMetaMap: Record<string, FirebaseFirestore.DocumentReference> = {};

        for (const targetUser of targetUsernames) {
            if (typeof targetUser !== 'string' || !targetUser || targetUser.includes('/')) continue;
            const account = targetUser === userId ? userData : (await db.collection('users').doc(targetUser).get()).data();
            if (!account?.uid || account.isSubHome === true) continue;
            if (targetUser === ownerAccount) {
                if (account.uid !== userData.uid) continue;
            } else {
                const request = { user: { uid: account.uid, accountId: targetUser, role: 'user' as const } };
                const home = { id: userId, ref: userDoc.ref, data: userData };
                if (!checkUserPermission(request, home) || (deviceId && !hasMemberDeviceAccess(request, home, deviceId))) continue;
            }
            const userLang = account.language || 'vi';

            let query: FirebaseFirestore.Query = db.collection('users').doc(targetUser).collection('sessions').where('isActive', '==', true);
            if (trustedOnly) {
                query = query.where('isTrusted', '==', true);
            }
            const sessionsSnapshot = await query.get();
            sessionsSnapshot.forEach(doc => {
                const data = doc.data();
                if (data.fcmToken && typeof data.fcmToken === 'string' && data.fcmToken.trim().length > 15) {
                    const token = data.fcmToken.trim();
                    tokenMetaMap[token] = doc.ref;
                    if (userLang === 'en') {
                        tokensEn.push(token);
                    } else {
                        tokensVi.push(token);
                    }
                }
            });
        }

        const handleBatchResponse = async (response: any, tokensList: string[]) => {
            if (!response || !Array.isArray(response.responses)) return;
            const deadRefs: FirebaseFirestore.DocumentReference[] = [];
            response.responses.forEach((res: any, idx: number) => {
                if (!res.success && res.error) {
                    const errCode = res.error.code || '';
                    if (
                        errCode === 'messaging/registration-token-not-registered' ||
                        errCode === 'messaging/invalid-registration-token' ||
                        errCode === 'messaging/invalid-argument'
                    ) {
                        const deadToken = tokensList[idx];
                        if (deadToken && tokenMetaMap[deadToken]) {
                            deadRefs.push(tokenMetaMap[deadToken]);
                        }
                    }
                }
            });

            if (deadRefs.length > 0) {
                try {
                    const batch = db.batch();
                    deadRefs.forEach(ref => batch.update(ref, { isActive: false, unregisterReason: 'fcm_dead_token' }));
                    await batch.commit();
                    console.log(`[FCM PRUNE] 🧹 Đã vô hiệu hóa ${deadRefs.length} phiên chứa token chết.`);
                } catch (e) {
                    console.warn('[FCM PRUNE] ⚠️ Lỗi dọn dẹp session chết:', e);
                }
            }
        };

        const promises: Promise<any>[] = [];

        if (tokensVi.length > 0) {
            promises.push(
                getMessaging().sendEachForMulticast({
                    notification: messageContentVi,
                    data: { category: category, homeId: actualHomeId },
                    tokens: tokensVi,
                }).then(res => handleBatchResponse(res, tokensVi))
            );
        }

        if (tokensEn.length > 0) {
            promises.push(
                getMessaging().sendEachForMulticast({
                    notification: messageContentEn,
                    data: { category: category, homeId: actualHomeId },
                    tokens: tokensEn,
                }).then(res => handleBatchResponse(res, tokensEn))
            );
        }

        await Promise.all(promises);
    } catch (error) {
        console.error('[FIREBASE ERROR] ❌ Lỗi gửi thông báo FCM:', error);
    }
}

const lastHistoryDebounce: Record<string, number> = {};

export async function logHistoryAndNotify(userId: string, devId: string, actionText: string, source: string) {
    const historyKey = `${userId}:${devId}:${actionText}`;
    const nowMs = Date.now();
    if (lastHistoryDebounce[historyKey] && (nowMs - lastHistoryDebounce[historyKey] < 4000)) {
        return; // Đã ghi nhận trong 4s qua -> Bỏ qua để chống spam Database & Notification
    }
    lastHistoryDebounce[historyKey] = nowMs;
    try {
        let targetEmail: string | null = null;
        let deviceName = `Thiết bị ${devId}`;
        let language = 'vi';

        const userDoc = await db.collection('users').doc(userId).get();
        if (userDoc.exists) {
            targetEmail = userDoc.id;
            const data = userDoc.data() || {};
            if (data.language) language = data.language;
            const devices = data.devices || [];
            const dev = devices.find((d: any) => d.id === devId);
            if (dev) deviceName = dev.name;
        }

        const isEn = language === 'en';

        if (targetEmail) {
            const historyRef = db.collection('users').doc(targetEmail).collection('history');
            await historyRef.add({
                deviceName: deviceName,
                action: actionText,
                source: source,
                timestamp: FieldValue.serverTimestamp(),
            });

            // Giữ lại 100 bản ghi mới nhất
            try {
                const snapshot = await historyRef.orderBy('timestamp', 'desc').offset(100).get();
                if (!snapshot.empty) {
                    const batch = db.batch();
                    snapshot.docs.forEach(doc => batch.delete(doc.ref));
                    await batch.commit();
                }
            } catch(e) {}
        }

        const bodyVi = `${deviceName} vừa được ${actionText} (Nguồn: ${source})`;
        const bodyEn = `${deviceName} was just turned ${actionText === 'BẬT' ? 'ON' : 'OFF'} (Source: ${source})`;

        const notificationVi = {
            title: 'ZenHome',
            body: bodyVi
        };

        const notificationEn = {
            title: 'ZenHome',
            body: bodyEn
        };

        await sendPushToUserTokens(userId, notificationVi, notificationEn, isEn, false, source, null, 'home', devId);
        console.log(`[FIREBASE] 📝 Đã ghi lịch sử & bắn Push cho ${deviceName}: ${actionText} (Nguồn: ${source})`);

    } catch (error) {
        console.error("[FIREBASE ERROR] ❌ Lỗi khi ghi lịch sử/thông báo:", error);
    }
}

const lastOfflinePushTimes: Record<string, number> = {};

export async function notifyOffline(userId: string, devId: string) {
    try {
        if (!devId || devId.startsWith('room_') || devId === 'sync' || devId === 'unknown') {
            return; // Bỏ qua deviceId rác
        }

        const cooldownKey = `${userId}_${devId}`;
        const now = Date.now();
        // Chống bão thông báo: Không bắn push lặp lại cho cùng 1 thiết bị trong 10 phút
        if (lastOfflinePushTimes[cooldownKey] && (now - lastOfflinePushTimes[cooldownKey] < 600000)) {
            console.log(`[COOLDOWN] ⏳ Bỏ qua bắn Push ngoại tuyến lặp lại cho ${devId} của user ${userId} (đã báo trong 10 phút qua).`);
            return;
        }
        lastOfflinePushTimes[cooldownKey] = now;

        let targetEmail: string | null = null;
        let deviceName = `Thiết bị ${devId}`;
        let language = 'vi';

        const userDoc = await db.collection('users').doc(userId).get();
        if (userDoc.exists) {
            targetEmail = userDoc.id;
            const data = userDoc.data() || {};
            if (data.language) language = data.language;
            const devices = data.devices || [];
            const dev = devices.find((d: any) => d.id === devId);
            if (dev) deviceName = dev.name;
        }

        const isEn = language === 'en';

        if (targetEmail) {
            const historyRef = db.collection('users').doc(targetEmail).collection('history');
            await historyRef.add({
                deviceName: deviceName,
                action: isEn ? 'Disconnected / Unresponsive' : 'Mất kết nối / Không phản hồi',
                timestamp: FieldValue.serverTimestamp(),
            });
            
            try {
                const snapshot = await historyRef.orderBy('timestamp', 'desc').offset(100).get();
                if (!snapshot.empty) {
                    const batch = db.batch();
                    snapshot.docs.forEach(doc => batch.delete(doc.ref));
                    await batch.commit();
                }
            } catch(e) {}
        } else {
            console.log(`[FIREBASE] ⚠️ Không tìm thấy user ${userId}, dọn dẹp tài khoản rác khỏi luồng kiểm tra.`);
            // Dọn dẹp khỏi RAM
            Object.keys(state.activeSchedules).forEach(topic => {
                if (topic.startsWith(`${userId}___`)) {
                    delete state.activeSchedules[topic];
                    void deleteScheduleFromFirebase(topic).catch(() => console.error('[FIREBASE] Schedule cleanup failed'));
                }
            });
            Object.keys(state.pendingTasks).forEach(topic => {
                if (topic.startsWith(`${userId}/`)) {
                    if (state.pendingTasks[topic]?.intervalId) {
                        clearInterval(state.pendingTasks[topic].intervalId);
                    }
                    delete state.pendingTasks[topic];
                }
            });
            Object.keys(state.activeTimers || {}).forEach(timerKey => {
                if (timerKey.startsWith(`${userId}/`)) {
                    clearTimeout(state.activeTimers[timerKey]);
                    delete state.activeTimers[timerKey];
                }
            });
            return;
        }

        const notificationVi = {
            title: '⚠️ Cảnh báo Ngoại Tuyến',
            body: `${deviceName} không phản hồi lệnh. Thiết bị có thể đang offline!`
        };

        const notificationEn = {
            title: '⚠️ Offline Warning',
            body: `${deviceName} is unresponsive. The device might be offline!`
        };

        await sendPushToUserTokens(userId, notificationVi, notificationEn, isEn, false, 'important', null, 'home', devId);
        console.log(`[FIREBASE] ⚠️ Đã bắn Push Cảnh báo Offline cho ${deviceName}`);

    } catch (error) {
        console.error("[FIREBASE ERROR] ❌ Lỗi khi ghi Cảnh báo offline:", error);
    }
}

export async function processAlert(data: any, userEmail: string, userId: string) {
    try {
        let language = 'vi';
        const userDoc = await db.collection('users').doc(userEmail).get();
        if (userDoc.exists && userDoc.data()?.language) {
            language = userDoc.data()?.language;
        }
        const isEn = language === 'en';

        if (data.type === 'new_login') {
            const deviceName = data.deviceName || 'Thiết bị lạ';
            const location = data.location || 'Không rõ';

            const notificationVi = {
                title: '🛡️ Cảnh báo bảo mật',
                body: `Có thiết bị mới (${deviceName}) vừa đăng nhập vào tài khoản của bạn từ ${location}.`
            };
            const notificationEn = {
                title: '🛡️ Security Alert',
                body: `A new device (${deviceName}) just logged into your account from ${location}.`
            };

            await sendPushToUserTokens(userId, notificationVi, notificationEn, isEn, true, 'important', null, 'account');
            console.log(`[FIREBASE] 🛡️ Đã gửi FCM Cảnh báo đăng nhập mới cho ${userId} (Chỉ thiết bị tin cậy)`);
        }
        else if (data.type === 'trust_request') {
            const deviceName = data.deviceName || 'Thiết bị';
            const notificationVi = {
                title: '🔑 Yêu cầu cấp quyền',
                body: `Thiết bị "${deviceName}" đang xin cấp quyền Tin cậy. Mở app để phê duyệt.`
            };
            const notificationEn = {
                title: '🔑 Trust Request',
                body: `Device "${deviceName}" is requesting Trusted access. Open the app to approve.`
            };

            await sendPushToUserTokens(userId, notificationVi, notificationEn, isEn, true, 'important', null, 'account');
            console.log(`[FIREBASE] 🔑 Đã gửi FCM Yêu cầu Tin cậy cho ${userId} (Chỉ thiết bị tin cậy)`);
        }
        else if (data.type === 'automation_edit') {
            const author = data.author || 'Một thành viên';
            const actionName = data.actionName || 'đã chỉnh sửa thiết lập tự động hóa';
            const notificationVi = {
                title: '⚙️ Cập nhật Tự động hóa',
                body: `${author} ${actionName}.`
            };
            const notificationEn = {
                title: '⚙️ Automation Update',
                body: `${author} ${actionName}.`
            };

            await sendPushToUserTokens(userId, notificationVi, notificationEn, isEn, false, 'important');
            console.log(`[FIREBASE] ⚙️ Đã gửi FCM Cập nhật Tự động hóa cho ${userId}`);
        }
        else if (data.type === 'new_invite') {
            const inviter = data.inviter || 'Một ai đó';
            const notificationVi = {
                title: '📩 Lời mời Tham gia nhà',
                body: `${inviter} vừa mời bạn tham gia và điều khiển nhà của họ. Hãy mở app để xác nhận!`
            };
            const notificationEn = {
                title: '📩 Home Invitation',
                body: `${inviter} has invited you to join and control their home. Open the app to respond!`
            };

            await sendPushToUserTokens(userId, notificationVi, notificationEn, isEn, false, 'important', null, 'account');
            console.log(`[FIREBASE] 📩 Đã gửi FCM Lời mời vào nhà cho ${userId}`);
        }
    } catch (error) {
        console.error('[FIREBASE ERROR] ❌ Lỗi gửi thông báo Cảnh báo:', error);
    }
}

export async function sendAppVersionUpdateFCM(versionData: any) {
    try {
        const {
            latestVersion,
            latestBuildNumber,
            titleVi,
            titleEn,
            releaseNotesVi,
            releaseNotesEn,
            isForceUpdate,
            downloadUrl,
            directApkUrl
        } = versionData;

        const vTitleVi = titleVi || `🚀 Bản Cập Nhật ZenHome v${latestVersion}`;
        const vTitleEn = titleEn || `🚀 ZenHome Update v${latestVersion}`;
        
        const rawNoteVi = releaseNotesVi ? String(releaseNotesVi).split('\n')[0].replace(/^[•\-\*]\s*/, '').trim() : '';
        const vBodyVi = rawNoteVi ? `${rawNoteVi} (Build ${latestBuildNumber})` : `Phiên bản mới v${latestVersion} (Build ${latestBuildNumber}) đã sẵn sàng. Nhấn để nâng cấp!`;

        const rawNoteEn = releaseNotesEn ? String(releaseNotesEn).split('\n')[0].replace(/^[•\-\*]\s*/, '').trim() : '';
        const vBodyEn = rawNoteEn ? `${rawNoteEn} (Build ${latestBuildNumber})` : `New version v${latestVersion} (Build ${latestBuildNumber}) is available. Tap to update!`;

        const payloadData: Record<string, string> = {
            category: 'app_update',
            type: 'version_update',
            version: String(latestVersion || '1.7.0'),
            buildNumber: String(latestBuildNumber || '170'),
            isForceUpdate: String(Boolean(isForceUpdate)),
            downloadUrl: String(downloadUrl || ''),
            directApkUrl: String(directApkUrl || ''),
            publishedAt: new Date().toISOString(),
        };

        console.log(`[FCM BROADCAST] 🚀 Bắt đầu phát sóng thông báo v${latestVersion} (Build ${latestBuildNumber}) tới toàn bộ thiết bị...`);

        // 1. Gửi qua FCM Topics
        const pVi = getMessaging().send({
            topic: 'all_users_vi',
            notification: {
                title: vTitleVi,
                body: vBodyVi,
            },
            data: {
                ...payloadData,
                lang: 'vi',
            },
        }).then(() => console.log('[FCM TOPIC] ✅ Đã gửi tới topic all_users_vi'))
          .catch(err => console.warn('[FCM TOPIC] all_users_vi:', err.message));

        const pEn = getMessaging().send({
            topic: 'all_users_en',
            notification: {
                title: vTitleEn,
                body: vBodyEn,
            },
            data: {
                ...payloadData,
                lang: 'en',
            },
        }).then(() => console.log('[FCM TOPIC] ✅ Đã gửi tới topic all_users_en'))
          .catch(err => console.warn('[FCM TOPIC] all_users_en:', err.message));

        const pAll = getMessaging().send({
            topic: 'all_users',
            notification: {
                title: vTitleVi,
                body: vBodyVi,
            },
            data: {
                ...payloadData,
                lang: 'vi',
            },
        }).then(() => console.log('[FCM TOPIC] ✅ Đã gửi tới topic all_users'))
          .catch(err => console.warn('[FCM TOPIC] all_users:', err.message));

        // 2. Gửi trực tiếp Multicast tới Tokens
        const pTokens = (async () => {
            try {
                const usersSnap = await db.collection('users').get();
                const tokensVi: string[] = [];
                const tokensEn: string[] = [];

                for (const userDoc of usersSnap.docs) {
                    const userData = userDoc.data() || {};
                    const userLang = (userData.language || 'vi').toLowerCase();

                    const sessionsSnap = await userDoc.ref.collection('sessions').where('isActive', '==', true).get();
                    sessionsSnap.forEach(sDoc => {
                        const token = sDoc.data()?.fcmToken;
                        if (token && typeof token === 'string' && token.trim().length > 15) {
                            if (userLang === 'en') {
                                tokensEn.push(token.trim());
                            } else {
                                tokensVi.push(token.trim());
                            }
                        }
                    });
                }

                const uniqueVi = [...new Set(tokensVi)];
                const uniqueEn = [...new Set(tokensEn)];

                const directSends: Promise<any>[] = [];
                if (uniqueVi.length > 0) {
                    directSends.push(
                        getMessaging().sendEachForMulticast({
                            tokens: uniqueVi,
                            notification: {
                                title: vTitleVi,
                                body: vBodyVi,
                            },
                            data: {
                                ...payloadData,
                                lang: 'vi',
                            },
                        }).then(r => console.log(`[FCM DIRECT] ✅ Đã gửi thông báo tới ${r.successCount}/${uniqueVi.length} tokens thiết bị tiếng Việt`))
                          .catch(e => console.warn('[FCM DIRECT] Lỗi gửi tokens VI:', e.message))
                    );
                }

                if (uniqueEn.length > 0) {
                    directSends.push(
                        getMessaging().sendEachForMulticast({
                            tokens: uniqueEn,
                            notification: {
                                title: vTitleEn,
                                body: vBodyEn,
                            },
                            data: {
                                ...payloadData,
                                lang: 'en',
                            },
                        }).then(r => console.log(`[FCM DIRECT] ✅ Đã gửi thông báo tới ${r.successCount}/${uniqueEn.length} tokens thiết bị tiếng Anh`))
                          .catch(e => console.warn('[FCM DIRECT] Lỗi gửi tokens EN:', e.message))
                    );
                }

                await Promise.all(directSends);
            } catch (err: any) {
                console.warn('[FCM DIRECT TOKENS] Lỗi thu thập sessions:', err.message);
            }
        })();

        await Promise.all([pVi, pEn, pAll, pTokens]);
        console.log(`[FCM BROADCAST] 🌟 Đã hoàn tất gửi thông báo phiên bản mới v${latestVersion} đa ngôn ngữ.`);
        return { success: true };
    } catch (err: any) {
        console.error('[FCM BROADCAST ERROR] ❌ Lỗi phát hành thông báo:', err);
        return { success: false, error: err.message };
    }
}
