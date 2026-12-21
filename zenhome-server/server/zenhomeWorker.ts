import { addLog } from './zenhomeState';
import { setupMqttHandlers } from './core/mqttHandler';
import { loadSchedulesFromFirebase, startCronJob } from './core/schedules';
import { sendCommandWithRetry as realSendCommandWithRetry } from './core/devices';
import { startListeningToAlerts, startListeningToDeleteRequests, startListeningToUnlinkRequests } from './core/listeners';
import { loadTimersFromFirebase } from './core/timers';
import { startJunkAccountCleanupCron, cleanJunkAccounts as realCleanJunkAccounts } from './core/cleanup';
import { db } from './core/firebase';
import { setupLoggerHook } from './loggerHook';
import { initDeviceStateBackup } from './core/deviceStateBackup';

let isWorkerRunning = false;

// 1. Bridge for sendCommandWithRetry (Used by Admin Dashboard UI)
export function sendCommandWithRetry(baseTopic: string, stateStr: string, source: string = 'action') {
    return realSendCommandWithRetry(baseTopic, stateStr, source);
}

// 2. Bridge for cleanJunkAccounts
export async function cleanJunkAccounts() {
    return await realCleanJunkAccounts();
}

// 3. Admin manual delete request
export async function executeDeleteAccountRequest(username: string, uid: string) {
    if (typeof username !== 'string' || !username || username.includes('/') || !uid) return false;
    return db.runTransaction(async tx => {
        const ref = db.collection('delete_requests').doc(username);
        const [profile, pending] = await tx.getAll(db.collection('users').doc(username), ref);
        if (pending.exists) return pending.get('uid') === uid;
        if (profile.get('uid') !== uid || profile.get('isSubHome') === true) return false;
        tx.create(ref, { uid, timestamp: new Date().toISOString() });
        return true;
    });
}

// 4. Initialize real backend
export function initZenHomeWorker() {
    if (isWorkerRunning) return;
    isWorkerRunning = true;

    // Load the custom logger hook to sync console.log to Admin UI via WebSockets
    setupLoggerHook();
    
    addLog('[SYSTEM]', `========================================================`, 'info');
    addLog('[SYSTEM]', `🚀 Khởi chạy Máy chủ Node.js ZenHome (Real Backend Integrated)`, 'success');
    addLog('[SYSTEM]', `========================================================`, 'info');

    try {
        setupMqttHandlers();
        initDeviceStateBackup();
        loadSchedulesFromFirebase().catch(e => console.error('[WORKER] Error loading schedules:', e));
        loadTimersFromFirebase().catch(e => console.error('[WORKER] Error loading timers:', e));
        startCronJob(realSendCommandWithRetry);
        startListeningToAlerts();
        startListeningToDeleteRequests();
        startListeningToUnlinkRequests();
        startJunkAccountCleanupCron();
        addLog('[SYSTEM]', `✅ Tích hợp module backend TypeScript thành công!`, 'success');
    } catch (e: any) {
        addLog('[ERROR]', `❌ Lỗi khởi chạy core module: ${e.message}`, 'error');
    }
}
