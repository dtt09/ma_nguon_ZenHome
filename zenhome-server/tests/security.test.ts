import { canRedeemEnrollment, pendingEnrollmentTickets } from '../server/core/enrollmentTicket';
import { matchesHubBinding, hubTelemetryKey } from '../server/core/hubIdentity';
import test from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createHash, createHmac, X509Certificate } from 'node:crypto';
import { allowsHomeTopic, canEditAutomation, checkUserPermission, parseDeviceBaseTopic } from '../server/core/accessPolicy';
import { signHubAdmin, signRelay, verifyRelayState } from '../server/core/relayEnvelope';
import { temperatureSafetyStatus } from '../server/core/temperatureStatus';
import { generateHubMqttCredentials, validateHubTopicAccess } from '../server/core/mqttAclService';
import { generateHubClientCert, verifyHubClientCertificate } from '../server/core/clientCertManager';
import { recordInScope, validRecordPatch } from '../server/core/automationRecord';

const topic = 'home/AABBCCDDEEFF/bed/lamp';
const home = { id: 'home', ref: {}, data: { uid: 'owner-uid', macAddress: 'AA:BB:CC:DD:EE:FF',
  sharedWith: ['member'], memberUids: { member: 'member-uid' }, automationEditors: ['member'],
  memberDevicePermissions: { member: ['lamp'] }, devices: [{ id: 'lamp', room: 'bed' }, { id: 'fan', room: 'bed' }] } };
const member = { user: { uid: 'member-uid', accountId: 'member', role: 'user' as const } };

test('home, membership UID and room/device must agree', () => {
  assert.ok(allowsHomeTopic(member, home, topic));
  assert.ok(allowsHomeTopic(member, home, 'home/AA:BB:CC:DD:EE:FF/bed/lamp'));
  for (const changed of ['other/AABBCCDDEEFF/bed/lamp', 'home/AABBCCDDEE00/bed/lamp', 'home/AABBCCDDEEFF/kitchen/lamp', 'home/AABBCCDDEEFF/bed/fan'])
    assert.equal(allowsHomeTopic(member, home, changed), false);
  assert.equal(parseDeviceBaseTopic('home/ESP32_MAC/bed/lamp'), null);
  assert.ok(canEditAutomation(member, home));
  assert.equal(checkUserPermission({ user: { ...member.user, uid: 'different-uid' } }, home), false);
  const disabled = { ...home, data: { ...home.data, disabledUids: ['member-uid'] } };
  assert.equal(allowsHomeTopic(member, disabled, topic), false);
  assert.equal(canEditAutomation(member, disabled), false);
});

test('delegated automation uses the same device scope for scenes, schedules and timers', () => {
  const delegated = { ...home, data: { ...home.data, automationEditors: [], memberRoles: { member: 'co_owner' } } };
  assert.ok(canEditAutomation(member, delegated));
  const other = topic.replace('/lamp', '/fan');
  assert.ok(recordInScope(member, delegated, 'scenes', { actions: { [topic]: '1' } }));
  assert.equal(recordInScope(member, delegated, 'scenes', { actions: { [topic]: '1', [other]: '0' } }), false);
  assert.equal(recordInScope(member, delegated, 'schedules', { topics: [topic, other] }), false);
  assert.equal(recordInScope(member, delegated, 'timers', { topic: other }), false);
  assert.equal(validRecordPatch('scenes', { 'actions.other': '1' }), false);
  assert.equal(allowsHomeTopic(member, { ...home, data: { ...home.data, memberDevicePermissions: { member: [] } } }, topic), false);
  assert.equal(canEditAutomation(member, { ...delegated, data: { ...delegated.data, memberRoles: { member: 'owner' } } }), false);
});

test('relay ACK authenticates direction, topic, value, nonce and age', () => {
  const token = 'A'.repeat(43);
  const digest = createHash('sha256').update(token).digest('hex');
  const now = 1_800_000_000_000;
  const nonce = 'a'.repeat(32);
  const ack = signRelay('state-v1', topic, '1', digest, String(now), nonce);
  const expected = createHmac('sha256', Buffer.from(digest, 'hex')).update(['state-v1', topic, '1', String(now), nonce].join('\n')).digest('hex');
  assert.equal(ack.sig, expected);
  assert.ok(verifyRelayState(topic, ack, digest, now));
  assert.equal(verifyRelayState(topic, signRelay('relay-v1', topic, '1', digest, String(now), nonce), digest, now), false);
  assert.equal(verifyRelayState(topic, { ...ack, state: '0' }, digest, now), false);
  assert.equal(verifyRelayState(topic, ack, digest, now + 60_001), false);
  assert.equal(verifyRelayState(topic + '2', ack, digest, now), false);
  const ota = signHubAdmin('home/AABBCCDDEEFF/system/ota_update', { version: '1' }, digest, String(now), nonce);
  const hash = createHash('sha256').update(ota.data).digest('hex');
  assert.equal(ota.sig, createHmac('sha256', Buffer.from(digest, 'hex')).update(['admin-v1', 'home/AABBCCDDEEFF/system/ota_update', hash, String(now), nonce].join('\n')).digest('hex'));
});

test('old or offline temperature readings never report SAFE_NORMAL', () => {
  const now = Date.now();
  const sample = { updatedAt: new Date(now).toISOString(), temp: 24 };
  assert.equal(temperatureSafetyStatus(sample, true, now), 'SAFE_NORMAL');
  assert.equal(temperatureSafetyStatus({ ...sample, temp: 50 }, true, now), 'FIRE_ALERT_DANGER');
  assert.equal(temperatureSafetyStatus(sample, false, now), 'STALE_DATA');
  assert.equal(temperatureSafetyStatus(sample, true, now + 610_000), 'STALE_DATA');
  assert.equal(temperatureSafetyStatus(null, true, now), 'WAITING_FOR_DATA');
});

test('broker templates restrict both direction and namespace', () => {
  const policy = generateHubMqttCredentials('AA:BB:CC:DD:EE:FF', 'home');
  assert.ok(validateHubTopicAccess(policy.username, topic + '/cmd', 'sub', policy));
  assert.ok(validateHubTopicAccess(policy.username, topic + '/state', 'pub', policy));
  assert.ok(validateHubTopicAccess(policy.username, 'home/AABBCCDDEEFF/+/+/cmd', 'sub', policy));
  assert.equal(validateHubTopicAccess(policy.username, '+/AABBCCDDEEFF/+/+/cmd', 'sub', policy), false);
  assert.equal(validateHubTopicAccess(policy.username, topic + '/cmd', 'pub', policy), false);
  assert.equal(validateHubTopicAccess(policy.username, topic.replace('home','other') + '/state', 'pub', policy), false);
});

test('telemetry follows home, owner and enrollment across MAC aliases and hardware reassignment', () => {
  const old = { uid: 'owner', macAddress: 'AA:BB:CC:DD:EE:FF' };
  const mac = 'AABBCCDDEEFF';
  const binding = { ownerUid: old.uid, homeId: 'first' };
  assert.ok(matchesHubBinding('first', old, mac, binding));
  assert.equal(hubTelemetryKey('first', old), hubTelemetryKey('first', { ...old, macAddress: mac }));
  for (const [id, data] of [['next', old], ['first', { ...old, uid: 'other' }],
      ['first', { ...old, hubBindingId: 'new' }]] as const) {
    assert.equal(matchesHubBinding(id, data, mac, binding), false);
    assert.notEqual(hubTelemetryKey(id, data), hubTelemetryKey('first', old));
  }
  assert.equal(hubTelemetryKey('first', { uid: 'owner' }), null);
});

test('issued client certificate validates against the configured test CA', () => {
  const dir = mkdtempSync(join(tmpdir(), 'zenhome-ca-test-'));
  const cert = join(dir, 'ca.pem'), key = join(dir, 'ca.key');
  const previousCert = process.env.ZENHOME_ROOT_CA_CERT, previousKey = process.env.ZENHOME_ROOT_CA_KEY;
  try {
    execFileSync('openssl', ['req', '-x509', '-newkey', 'ec', '-pkeyopt', 'ec_paramgen_curve:prime256v1', '-nodes',
      '-subj', '/CN=ZenHome test only', '-days', '2', '-addext', 'basicConstraints=critical,CA:TRUE', '-keyout', key, '-out', cert], { stdio: 'ignore' });
    process.env.ZENHOME_ROOT_CA_CERT = readFileSync(cert, 'utf8');
    process.env.ZENHOME_ROOT_CA_KEY = readFileSync(key, 'utf8');
    const issued = generateHubClientCert('AABBCCDDEEFF', 'home', { validityDays: 1 });
    assert.ok(new X509Certificate(issued.clientCertPem).subject.includes('hub_aabbccddeeff'));
    assert.ok(verifyHubClientCertificate(issued.clientCertPem));
    assert.equal(verifyHubClientCertificate(issued.caCertPem), false);
    assert.equal(verifyHubClientCertificate('invalid'), false);
  } finally {
    if (previousCert === undefined) delete process.env.ZENHOME_ROOT_CA_CERT; else process.env.ZENHOME_ROOT_CA_CERT = previousCert;
    if (previousKey === undefined) delete process.env.ZENHOME_ROOT_CA_KEY; else process.env.ZENHOME_ROOT_CA_KEY = previousKey;
    rmSync(dir, { recursive: true, force: true });
  }
});

test('enrollment requires the matching owner, token digest and an unexpired ticket', () => {
  const ticket = { ownerUid: 'owner-a', digest: 'digest-a', expiresAt: 2000 };
  assert.ok(canRedeemEnrollment(ticket, 'owner-a', 'digest-a', 1999));
  assert.equal(canRedeemEnrollment(ticket, 'owner-a', 'digest-b', 1999), false);
  assert.equal(canRedeemEnrollment(ticket, 'owner-b', 'digest-a', 1999), false);
  assert.equal(canRedeemEnrollment(ticket, 'owner-a', 'digest-a', 2000), false);
  assert.equal(canRedeemEnrollment({ ...ticket, expiresAt: undefined }, 'owner-a', 'digest-a', 1900), false);
  assert.deepEqual(pendingEnrollmentTickets(ticket, 'owner-a', 1999), [ticket]);
  const second = { ...ticket, digest: 'digest-b' };
  assert.deepEqual(pendingEnrollmentTickets({ tickets: [ticket, second, { ...ticket, expiresAt: 10 }] }, 'owner-a', 1999), [ticket, second]);
});
