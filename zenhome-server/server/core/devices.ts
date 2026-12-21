import { resolveRegisteredDevice } from './deviceAuthorization';
import { signRelay } from './relayEnvelope';
import { matchesHubBinding } from './hubIdentity';
import { db, FieldValue } from './firebase';

import { client } from './mqtt';

import { state } from './state';

import { notifyOffline, sendPushToUserTokens } from './notifications';



const MAX_RETRY = 3;

const MAX_PENDING_TASKS = 25; // Giới hạn hàng đợi chống tràn RAM (Anti Queue Overflow)



// ==========================================

// BỘ GỬI LỆNH CÓ RETRY (Timeout chống rò rỉ bộ nhớ & chống spam log & chống tràn hàng đợi)

// ==========================================

export async function sendCommandWithRetry(baseTopic: string, stateStr: string, source = 'action'): Promise<boolean> {
    try {
        if (!['0', '1'].includes(stateStr) || !client.connected) return false;
        const target = await resolveRegisteredDevice(baseTopic);
        if (!target) return false;
        const binding = await db.collection('hub_bindings').doc(target.macAddress).get();
        if (!matchesHubBinding(target.user.id, target.user.data, target.macAddress, binding.data())) return false;
        const digest = binding.get('digest');
        if (typeof digest !== 'string' || !/^[a-f0-9]{64}$/.test(digest)) return false;
        const stateTopic = target.baseTopic + '/state';
        const existing = state.pendingTasks[stateTopic];
        if (!existing && Object.keys(state.pendingTasks).length >= MAX_PENDING_TASKS) return false;
        if (existing?.intervalId) clearInterval(existing.intervalId);
        const envelope = signRelay('relay-v1', target.baseTopic, stateStr, digest);
        const payload = JSON.stringify(envelope);
        const publish = () => client.publish(target.baseTopic + '/cmd', payload, { qos: 1, retain: false });
        const task = state.pendingTasks[stateTopic] = {
            targetState: stateStr, source, nonce: envelope.nonce, retryCount: 0, startedAt: new Date().toISOString(),
            intervalId: setInterval(() => {
                if (++task.retryCount >= MAX_RETRY) {
                    clearInterval(task.intervalId);
                    delete state.pendingTasks[stateTopic];
                    if (!['network_sync_restore', 'power_safety', 'safety_default'].includes(source)) void notifyOffline(target.user.id, target.device.id);
                } else if (client.connected) publish();
            }, 3000),
        };
        publish();
        return true;
    } catch {
        console.error('[MQTT] Unable to authorize or send Hub command');
        return false;
    }
}

const lastPowerRestorePerUser: Record<string, number> = {};



export async function handleEspPowerRestored(userId: string, macAddress: string) {

    const now = Date.now();

    if (lastPowerRestorePerUser[userId] && (now - lastPowerRestorePerUser[userId] < 10000)) {

        console.log(`[ESP] ⏭️ Đã xử lý sự kiện có điện lại cho ${userId} gần đây (<10s). Bỏ qua sự kiện trùng lặp.`);

        return;

    }

    lastPowerRestorePerUser[userId] = now;



    try {

        let targetEmail: string | null = null;

        let devices: any[] = [];

        let language = 'vi';



        const userDoc = await db.collection('users').doc(userId).get();

        if (userDoc.exists) {

            targetEmail = userDoc.id;

            const data = userDoc.data() || {};

            if (data.language) language = data.language;

            devices = data.devices || [];

        }



        if (!targetEmail) return;

        const isEn = language === 'en';



        // TH1: MẤT ĐIỆN -> CÓ ĐIỆN LẠI PHẢI TẮT TOÀN BỘ THIẾT BỊ ĐỂ AN TOÀN ĐIỆN

        const { handlePowerRestored } = await import('./deviceStateBackup');

        await handlePowerRestored(userId, macAddress, devices, isEn);

    } catch (error) {

        console.error("[FIREBASE ERROR] ❌ Lỗi khi xử lý ESP power restored:", error);

    }

}



const lastNetworkRestorePerUser: Record<string, number> = {};



export async function handleEspNetworkRestored(userId: string, macAddress: string) {

    const now = Date.now();

    if (lastNetworkRestorePerUser[userId] && (now - lastNetworkRestorePerUser[userId] < 10000)) {

        console.log(`[ESP] ⏭️ Đã xử lý phục hồi mạng cho ${userId} gần đây (<10s). Bỏ qua sự kiện trùng lặp.`);

        return;

    }

    lastNetworkRestorePerUser[userId] = now;



    try {

        let targetEmail: string | null = null;

        let devices: any[] = [];

        let language = 'vi';



        const userDoc = await db.collection('users').doc(userId).get();

        if (userDoc.exists) {

            targetEmail = userDoc.id;

            const data = userDoc.data() || {};

            if (data.language) language = data.language;

            devices = data.devices || [];

        }



        if (!targetEmail) return;

        const isEn = language === 'en';



        // TH2: MẤT MẠNG -> CÓ MẠNG LẠI: CHỈ ĐỒNG BỘ TRẠNG THÁI LẦN CUỐI

        const { handleNetworkRestored } = await import('./deviceStateBackup');

        await handleNetworkRestored(userId, macAddress, devices, isEn);

    } catch (error) {

        console.error("[FIREBASE ERROR] ❌ Lỗi khi xử lý ESP network restored:", error);

    }

}
