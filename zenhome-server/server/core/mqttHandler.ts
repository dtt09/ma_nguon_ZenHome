import { hubTelemetryKey, matchesHubBinding } from './hubIdentity';
import { verifyRelayState } from './relayEnvelope';
const latestStateTime = new Map<string, number>();
import { normalizeMacAddress, getRegisteredDevice, parseDeviceBaseTopic } from './deviceAuthorization';
import { db, FieldValue } from './firebase';
import { client } from './mqtt';
import { state } from './state';
import { logHistoryAndNotify, sendPushToUserTokens } from './notifications';
import { recordDeviceState, recordEspOffline } from './deviceStateBackup';
import { addLog, broadcastSystemAlert } from '../zenhomeState';

export function setupMqttHandlers() {
    client.on('connect', () => {
        if (!state.mqttStatus) state.mqttStatus = { connected: true, broker: 'HiveMQ Cloud TLS 8883', reconnectCount: 0, lastConnectedAt: null, lastMessageAt: null };
        state.mqttStatus.connected = true;
        state.mqttStatus.lastConnectedAt = new Date().toISOString();
        console.log(`🔌 Background Worker NodeJS đã kết nối thành công vào MQTT Broker!`);
        client.subscribe(['+/+/+/+/state', '+/+/security/alert', '+/+/system/anomaly', '+/+/esp_status',
          '+/+/nhiet_do_trong_nha', '+/+/heartbeat', '+/+/system/ota_progress', '+/+/system/ota_result']);
    });

    client.on('error', (err: any) => {
        if (state.mqttStatus) state.mqttStatus.connected = false;
        console.error(`❌ Lỗi kết nối MQTT: ${err?.message || err}`);
    });

    client.on('reconnect', () => {
        if (state.mqttStatus) {
            state.mqttStatus.reconnectCount = (state.mqttStatus.reconnectCount || 0) + 1;
        }
        console.log('🔄 Đang thử kết nối lại MQTT...');
    });

    client.on('offline', () => {
        if (state.mqttStatus) state.mqttStatus.connected = false;
        console.log('⚠️ MQTT đang offline.');
    });

    client.on('close', () => {
        if (state.mqttStatus) state.mqttStatus.connected = false;
    });

    client.on('message', (topic: string, message: Buffer, packet: any) => {
        void handleMessage(topic, message, packet).catch(() => console.error('[MQTT] Message rejected or backing store unavailable'));
    });
}

async function handleMessage(topic: string, message: Buffer, packet: any) {
        if (state.mqttStatus) state.mqttStatus.lastMessageAt = new Date().toISOString();
        if (message.length > 16 * 1024 || topic.length > 256) return;
        const payload = message.toString();
        
        // Bỏ qua gói tin rỗng (dùng để xóa retained messages)
        if (payload === "") return;
        
        const topicParts = topic.split('/');

        if (!/^[A-Za-z0-9_@.-]+$/.test(topicParts[0]) || ['.', '..'].includes(topicParts[0])) return;
        const mac = normalizeMacAddress(topicParts[1]);
        if (!mac || !/^[0-9A-F]{12}$/.test(mac)) return;
        const suffix = topicParts.slice(2).join('/');
        const deviceEvent = topicParts.length === 5 && topicParts[4] === 'state';
        if (!deviceEvent && !['security/alert', 'system/anomaly', 'esp_status', 'nhiet_do_trong_nha',
          'heartbeat', 'system/ota_progress', 'system/ota_result'].includes(suffix)) return;
        // ACLs at the broker authenticate the publisher. A topic alone cannot prove sender identity.
        const [home, binding] = await db.getAll(db.collection('users').doc(topicParts[0]), db.collection('hub_bindings').doc(mac));
        const data = home.data();
        if (!data || !matchesHubBinding(home.id, data, mac, binding.data())) return;
        const telemetryKey = hubTelemetryKey(home.id, data)!;
        const registered = { id: home.id, ref: home.ref, data };
        if (deviceEvent && (!parseDeviceBaseTopic(topicParts.slice(0, 4).join('/')) ||
          !getRegisteredDevice(registered, topicParts[2], topicParts[3]))) return;
        // Retained presence has no enrollment identifier or timestamp. Live heartbeats refresh it.
        if (packet?.retain) return;
        // 0.1 BẮT CẢNH BÁO BẪY XÂM NHẬP (INTRUSION DETECTION HONEY-TOKEN ALERT)
        if (topic.endsWith('/security/alert')) {
            const userId = topicParts[0];
            try {
                const alertData = JSON.parse(payload);
                console.warn(`[SECURITY ALERT] 🚨 PHÁT HIỆN DÒ QUÉT XÂM NHẬP! User: ${userId}, Attacker IP: ${alertData.attackerIp}, Trap: ${alertData.trap}`);
                addLog('BẢO MẬT', `🚨 Phát hiện thiết bị IP ${alertData.attackerIp} dò quét bẫy ${alertData.trap}! Đã tự động chặn 24h.`, 'warn');

                // Bắn thông báo đẩy khẩn cấp tới ứng dụng di động của gia chủ
                sendPushToUserTokens(
                    userId,
                    {
                        title: '🚨 CẢNH BÁO AN NINH GIA ĐÌNH',
                        body: `Phát hiện thiết bị lạ tại IP ${alertData.attackerIp} đang dò quét bẫy ${alertData.trap}! Đã tự động khóa IP này 24 giờ.`
                    },
                    {
                        title: '🚨 SECURITY ALERT',
                        body: `Intrusion scan detected from IP ${alertData.attackerIp} on trap ${alertData.trap}! IP blacklisted for 24 hours.`
                    }
                );
            } catch (err: any) {
                console.error('[SECURITY ALERT] ❌ Lỗi xử lý cảnh báo an ninh:', err.message);
            }
            return;
        }

        // 0.2 BẮT CẢNH BÁO DỊ THƯỜNG PHẦN CỨNG ESP32 (HARDWARE ANOMALY INGESTION - RELAY CHATTERING, BROWNOUT, OVERCURRENT)
        if (topic.endsWith('/system/anomaly')) {
            let alertData: any = {};
            try {
                alertData = JSON.parse(payload);
            } catch (err: any) {
                alertData = { raw: payload, error: 'JSON_PARSE_ERROR' };
            }

            const homeId = home.id;
            const macAddress = mac;
            const anomalyType = alertData.type || 'HARDWARE_ANOMALY';
            const pin = alertData.pin !== undefined ? alertData.pin : 'N/A';
            const action = alertData.action || 'LOCKED_OFF';

            const alertTitle = anomalyType === 'RELAY_CHATTERING_ANOMALY'
                ? `🚨 RƠ-LE CHÂN ${pin} ĐÓNG NGẮT BẤT THƯỜNG (CHATTERING/CHẬP TẢI)`
                : `🚨 CẢNH BÁO DỊ THƯỜNG PHẦN CỨNG: ${anomalyType}`;

            const alertDesc = anomalyType === 'RELAY_CHATTERING_ANOMALY'
                ? `Phát hiện rơ-le chân ${pin} tại Hub ${macAddress} dao động > 6 lần/2s. Hệ thống đã tự động ngắt an toàn và khóa chân pin 30 giây.`
                : `Cảnh báo dị thường từ Hub ${macAddress}: ${JSON.stringify(alertData)}`;

            console.warn(`[HARDWARE ANOMALY] 🚨 ${alertTitle} - Hub: ${macAddress}, Home: ${homeId}, Action: ${action}`);
            addLog('NGUY HIỂM', `⚠️ [HARDWARE ANOMALY] ${alertTitle} tại Hub ${macAddress}! Hành động: ${action}`, 'error');

            const alertRecord = {
                id: `alert_${Date.now()}_${Math.random().toString(36).substring(2, 7)}`,
                timestamp: new Date().toISOString(),
                createdAt: Date.now(),
                level: 'CRITICAL',
                topic,
                homeId,
                macAddress,
                type: anomalyType,
                pin,
                action,
                title: alertTitle,
                message: alertDesc,
                rawPayload: payload,
            };

            // 1. Ghi tức thì vào Firestore collection 'system_alerts' (Level: CRITICAL)
            db.collection('system_alerts').doc(alertRecord.id).set(alertRecord).catch((dbErr: any) => {
                console.error('[HARDWARE ANOMALY] ❌ Lỗi ghi Firestore system_alerts:', dbErr.message);
            });

            // 2. Phát sóng thời gian thực qua WebSocket event 'system_alert' tới Web Admin
            broadcastSystemAlert(alertRecord);

            // 3. Bắn push notification khẩn cấp tới gia chủ (homeId/userId)
            if (homeId && homeId !== 'unknown') {
                sendPushToUserTokens(
                    homeId,
                    {
                        title: alertTitle,
                        body: alertDesc,
                    },
                    {
                        title: `🚨 HARDWARE ANOMALY DETECTED`,
                        body: `Relay pin ${pin} chattering detected on device ${macAddress}. Emergency safe locked.`,
                    }
                );
            }
            return;
        }

        // 0. BẮT SỰ KIỆN ESP32 ONLINE / OFFLINE (Có điện / Mất điện)
        if (suffix === 'esp_status') {
            const online = ['online', 'online_power_restored', 'online_network_restored'].includes(payload);
            if (!online && payload !== 'offline') return;
            state.espOnlineStatus[telemetryKey] = { isOnline: online, lastSeen: new Date().toISOString() };
            const previous = state.offlineDebounceTimers[telemetryKey];
            if (previous) {
                clearTimeout(previous);
                delete state.offlineDebounceTimers[telemetryKey];
            }
            if (online) return;

            state.offlineDebounceTimers[telemetryKey] = setTimeout(async () => {
                delete state.offlineDebounceTimers[telemetryKey];
                try {
                    // Unlinking, re-enrollment or recovery during the grace period cancels the alert.
                    const stillOffline = await db.runTransaction(async tx => {
                        const [currentHome, currentBinding] = await tx.getAll(home.ref, binding.ref);
                        const current = currentHome.data();
                        if (!current || hubTelemetryKey(home.id, current) !== telemetryKey ||
                            !matchesHubBinding(home.id, current, mac, currentBinding.data()) ||
                            state.espOnlineStatus[telemetryKey]?.isOnline) return false;
                        tx.set(home.ref.collection('history').doc(), {
                            deviceName: 'Hub Trung Tâm (ESP32)',
                            action: 'Mất kết nối (Mất điện/Mất mạng) / Disconnected',
                            timestamp: FieldValue.serverTimestamp(),
                        });
                        return true;
                    });
                    if (stillOffline) {
                        recordEspOffline(home.id, mac);
                        await sendPushToUserTokens(home.id, {
                            title: '⚠️ Cảnh báo Hệ Thống', body: 'Hub trung tâm vừa offline. Có thể nhà bạn đang mất điện hoặc rớt mạng!',
                        }, {
                            title: '⚠️ System Alert', body: 'Central hub just went offline. Your home might have lost power or internet connection!',
                        }, false, false, 'important');
                    }
                } catch (err) {
                    console.error('[MQTT] Could not record Hub disconnection', err);
                }
            }, 35000);
            return;
        }

        // 0.5 NGHE NHIỆT ĐỘ TRONG NHÀ (TÍNH NĂNG AN TOÀN CHÁY NỔ)
        if (topicParts[topicParts.length - 1] === 'nhiet_do_trong_nha') {
            const temp = Number(payload);
            if (!Number.isFinite(temp) || !payload.trim() || packet?.retain) return;
            const userId = topicParts[0];

            if (!isNaN(temp)) {
                if (!state.latestIndoorTemp) state.latestIndoorTemp = {};
                state.latestIndoorTemp[telemetryKey] = { temp, updatedAt: new Date().toISOString() };
                if (!state.espOnlineStatus) state.espOnlineStatus = {};
                state.espOnlineStatus[telemetryKey] = { isOnline: true, lastSeen: new Date().toISOString() };
            }

            if (temp >= 50.0) {
                const now = Date.now();
                if (!state.lastTempAlert) state.lastTempAlert = {};
                
                if (!state.lastTempAlert[telemetryKey] || (now - state.lastTempAlert[telemetryKey] > 5 * 60 * 1000)) {
                    state.lastTempAlert[telemetryKey] = now;
                    console.log(`[ALERT] 🔥 Nhiệt độ nhà của user ${userId} quá cao: ${temp}°C`);

                    const notificationVi = {
                        title: '🔥 CẢNH BÁO CHÁY / NHIỆT ĐỘ CAO',
                        body: `Nhiệt độ trong nhà đang ở mức nguy hiểm (${temp}°C). Vui lòng kiểm tra ngay!`
                    };
                    const notificationEn = {
                        title: '🔥 HIGH TEMPERATURE / FIRE ALERT',
                        body: `Indoor temperature is at a dangerous level (${temp}°C). Please check immediately!`
                    };

                    sendPushToUserTokens(userId, notificationVi, notificationEn, false, false, 'important').catch(e => console.error(e));
                }
            }
            return;
        }

        // 0.85 BẮT HEARTBEAT TỪ ESP32 ĐỒNG BỘ PHIÊN BẢN FIRMWARE VÀ TRẠNG THÁI SỐNG
        if (topic.endsWith('/heartbeat')) {
            const userId = topicParts[0];
            try {
                const hb = JSON.parse(payload);
                if (hb.online === true && typeof hb.version === 'string') {
                    state.espOnlineStatus[telemetryKey] = { isOnline: true, lastSeen: new Date().toISOString() };
                    home.ref.update({
                        firmwareVersion: hb.version,
                        firmwareBuild: hb.build || 0,
                        lastHeartbeat: new Date().toISOString(),
                    }, { lastUpdateTime: home.updateTime! }).catch(() => {});
                }
            } catch (_) {}
            return;
        }

        // 0.9 BẮT TIẾN TRÌNH & KẾT QUẢ OTA TỪ ESP32
        if (topic.endsWith('/system/ota_progress')) {
            const macAddress = topicParts.length > 2 ? topicParts[1] : 'ESP32';
            try {
                const progData = JSON.parse(payload);
                if (progData.progress !== undefined) {
                    addLog('[OTA]', `⏳ Hub [${macAddress}] đang nạp Firmware: ${progData.progress}%`, 'info');
                }
            } catch (_) {}
            return;
        }

        if (topic.endsWith('/system/ota_result')) {
            const userId = topicParts[0];
            const macAddress = topicParts.length > 2 ? topicParts[1] : 'ESP32';
            try {
                const resultData = JSON.parse(payload);
                if (resultData.status === 'success') {
                    addLog('[OTA]', `🎉 Hub [${macAddress}] nâng cấp Firmware OTA thành công 100%! Đang khởi động lại...`, 'info');
                    if (db) {
                        home.ref.update({
                            firmwareVersion: resultData.version || '2.5.7',
                            firmwareBuild: resultData.build || 201,
                            lastFirmwareUpdate: new Date().toISOString(),
                        }, { lastUpdateTime: home.updateTime! }).catch(() => {});
                    }
                    sendPushToUserTokens(
                        userId,
                        {
                            title: '🎉 Nâng Cấp Firmware Thành Công',
                            body: `Hub trung tâm [${macAddress}] đã hoàn tất nạp firmware mới và đang khởi động lại.`
                        },
                        {
                            title: '🎉 Firmware Update Successful',
                            body: `Central Hub [${macAddress}] successfully updated firmware and is restarting.`
                        }
                    ).catch(() => {});
                } else {
                    addLog('[OTA]', `❌ Hub [${macAddress}] nâng cấp OTA thất bại: ${resultData.message || 'Lỗi không xác định'}`, 'warn');
                }
            } catch (_) {}
            return;
        }

        if (topicParts.length < 4) return;

        const action = topicParts.pop();
        const baseTopic = topicParts.join('/');

        // 1. ESP32 LÀM XONG -> GHI LỊCH SỬ & BẮN THÔNG BÁO PUSH
        if (action === 'state') {
            if (packet?.retain) return;
            const ackData = JSON.parse(payload);
            const canonical = [home.id, mac, topicParts[2], topicParts[3]].join('/');
            if (!verifyRelayState(canonical, ackData, binding.get('digest'), Date.now())) return;
            const time = Number(ackData.ts);
            if (time <= (latestStateTime.get(canonical) ?? 0)) return;
            const cutoff = Date.now() - 60_000;
            for (const [key, ts] of latestStateTime) if (ts < cutoff) latestStateTime.delete(key);
            latestStateTime.set(canonical, time);
            const actualState = ackData.state;
            const matchedPendingKey = canonical + '/state';
            await recordDeviceState(canonical, actualState, 'mqtt_state');
            const pending = state.pendingTasks[matchedPendingKey];
            if (pending && pending.targetState === actualState && pending.nonce === ackData.nonce) {
                console.log(`[SUCCESS] ✅ ESP32 đã BẬT/TẮT xong: ${baseTopic} -> ${actualState === '1' ? 'BẬT' : 'TẮT'}${ackData && ackData.cmdId ? ` (ACK cmdId: ${ackData.cmdId})` : ''}`);

                const userId = topicParts[0];
                const devId = topicParts[topicParts.length - 1];
                const actionText = actualState === '1' ? 'BẬT' : 'TẮT';
                const source = state.pendingTasks[matchedPendingKey].source || 'action';

                // Chống bão thông báo (Push Storm) khi phục hồi mạng hoặc an toàn nguồn điện:
                // Gia chủ đã nhận 1 thông báo tổng quan của hệ thống, không spam push cho từng relay riêng rẽ.
                const isSilentSync = source === 'network_sync_restore' || source === 'power_safety' || source === 'safety_default';
                if (!isSilentSync) {
                    logHistoryAndNotify(userId, devId, actionText, source);
                } else {
                    console.log(`[SILENT SYNC] 🔕 Không bắn push notification riêng lẻ cho ${devId} (Nguồn: ${source})`);
                }

                if (state.pendingTasks[matchedPendingKey]?.intervalId) {
                    clearInterval(state.pendingTasks[matchedPendingKey].intervalId);
                }
                delete state.pendingTasks[matchedPendingKey];
            }
            return;
        }

}
