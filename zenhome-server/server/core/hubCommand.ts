import { db } from './firebase';
import { client } from './mqtt';
import { normalizeMacAddress } from './deviceAuthorization';
import { signHubAdmin } from './relayEnvelope';
import { hubTelemetryKey, matchesHubBinding } from './hubIdentity';

export async function sendHubCommand(homeId: string, suffix: 'config' | 'members' | 'reset' | 'ota_update', command: object,
  expectedHome?: FirebaseFirestore.DocumentData) {
  if (!client.connected) return false;
  const home = await db.collection('users').doc(homeId).get();
  const mac = normalizeMacAddress(home.get('macAddress'));
  if (!mac || !home.get('uid')) return false;
  if (expectedHome && hubTelemetryKey(homeId, expectedHome) !== hubTelemetryKey(homeId, home.data()!)) return false;
  const binding = await db.collection('hub_bindings').doc(mac).get();
  if (!matchesHubBinding(homeId, home.data()!, mac, binding.data())) return false;
  const digest = binding.get('digest');
  if (typeof digest !== 'string' || !/^[0-9a-f]{64}$/.test(digest)) return false;
  const topic = [homeId, mac, 'system', suffix].join('/');
  const payload = JSON.stringify(signHubAdmin(topic, command, digest));
  if (Buffer.byteLength(payload) + Buffer.byteLength(topic) + 8 > 8192) return false;
  client.publish(topic, payload, { qos: 1, retain: false });
  return true;
}
