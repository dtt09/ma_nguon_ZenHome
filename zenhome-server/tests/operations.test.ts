import test, { type TestContext } from 'node:test';
import assert from 'node:assert/strict';
import sqlite3 from 'sqlite3';
import { alertTotals, appendActivity, parseActivityQuery, prepareActivity, readActivity, type ActivityEvent } from '../server/core/adminActivity';
import { clientMachine, describeActor, displayLabel } from '../server/core/activityContext';
import { sessionEvents, createSessionJournal } from '../server/core/sessionJournal';
import { parseLogQuery, readServerLog, redactLog } from '../server/core/serverLog';
import { createStoreProbe, scheduleHealth } from '../server/core/operations';
import { commandAction, membershipAction, bulkAction } from '../server/middlewares/adminActivity';

const now = 1_820_000_000_000;
const day = 86_400_000;
const scope = { days: 7, limit: 25 } as const;
const member = describeActor({ role: 'user', displayName: 'Nguyễn Đình An', authMethod: 'firebase' }, 'Mozilla/5.0 (Linux; Android 14) Chrome/120.0');
const event: ActivityEvent = { recordedAt: now, action: 'device.on', actor: member, durationMs: 18, status: 202 };
function memory(t: TestContext) {
  const db = new sqlite3.Database(':memory:');
  t.after(() => new Promise<void>((resolve, reject) => db.close(err => err ? reject(err) : resolve())));
  return db;
}
function exec(db: sqlite3.Database, sql: string) {
  return new Promise<void>((resolve, reject) => db.exec(sql, err => err ? reject(err) : resolve()));
}

test('upgrade retains older row identities and never claims to know their operator', async t => {
  const db = memory(t);
  await exec(db, `CREATE TABLE admin_activity(id INTEGER PRIMARY KEY AUTOINCREMENT, recordedAt INTEGER NOT NULL,
    action TEXT NOT NULL, status INTEGER, durationMs INTEGER NOT NULL);
    INSERT INTO admin_activity VALUES(91, ${now - 1000}, 'access.login', 200, 10)`);
  await Promise.all([prepareActivity(db), prepareActivity(db), appendActivity(db, event)]);
  const result = await readActivity(db, scope, now);
  assert.deepEqual(result.items.map(v => v.id), [92, 91]);
  assert.equal(result.items[0].name, 'Nguyễn Đình An');
  assert.equal(result.items[1].name, 'Chưa xác định');
  assert.equal(result.items[1].machine, 'Không rõ máy');
  assert.equal(result.items[1].role, 'unknown');
  assert.equal((await readActivity(db, { ...scope, role: 'unknown' }, now)).counts.total, 1);
});

test('real actor, device family and shared-key labels stay distinct from untrusted input', () => {
  assert.equal(member.machine, 'Android · Chrome');
  assert.equal(clientMachine('Mozilla/5.0 Windows NT 10.0 Chrome/110 Safari/537 Edg/120'), 'Windows · Edge');
  assert.equal(clientMachine('Mozilla/5.0 (iPhone; CPU iPhone OS) Safari/604'), 'iOS · Safari');
  assert.equal(clientMachine('Dart/3.6 (dart:io)'), 'Ứng dụng ZenHome');
  assert.equal(clientMachine('untrusted fixture value'), 'Không rõ máy');
  assert.equal(describeActor(undefined, 'node').name, 'Chưa xác thực');
  assert.equal(describeActor({ role: 'admin' }).method, 'shared');
  assert.equal(describeActor({ role: 'admin', authMethod: 'declared', displayName: 'Lan' }).method, 'declared');
  assert.match(describeActor({ role: 'admin', authMethod: 'passkey', passkeyName: 'Máy trực' }).machine, /Máy trực/);
  for (const value of ['person@example.org', '+84 912 345 678', 'Bearer secret', '<html>', 'x'.repeat(68), '10.1.2.3', { name: 'fixture' }]) {
    assert.equal(displayLabel(value), '');
  }
  assert.equal(displayLabel('  Minh\nAnh  '), 'Minh Anh');
  assert.equal(commandAction(false), 'device.off');
  assert.equal(commandAction('1'), 'device.on');
  assert.equal(commandAction({}), 'device.command');
  assert.equal(bulkAction({ body: { action: 'room_off' } } as any), 'device.bulkOff');
  assert.equal(membershipAction({ body: { action: 'remove' } } as any), 'home.remove');
  assert.equal(membershipAction({ body: { action: 'constructor' } } as any), 'home.membership');
});

test('role, attention and accent-insensitive searches operate on the entire time window', async t => {
  const db = memory(t);
  await appendActivity(db, { ...event, actor: { ...member, target: 'Đèn bếp' } });
  await appendActivity(db, { ...event, status: 403 });
  await appendActivity(db, { ...event, status: 500, actor: describeActor(undefined) });
  await appendActivity(db, { ...event, action: 'backup.restore', actor: describeActor({ role: 'admin' }) });
  const alerts = await readActivity(db, { ...scope, attention: true }, now);
  assert.deepEqual(alerts.counts, { total: 3, accepted: 1, denied: 1, error: 1 });
  assert.ok(alerts.items.every(i => i.attention));
  const lookup = (search: string) => readActivity(db, parseActivityQuery({ search })!, now);
  assert.equal((await lookup('nGUYEN Đình')).counts.total, 2);
  assert.equal((await lookup('den bep')).counts.total, 1);
  assert.equal((await lookup('Android')).counts.total, 2);
  assert.equal((await lookup('BAT THIET BI')).counts.total, 3);
  assert.equal((await lookup('%')).counts.total, 0);
  assert.equal((await readActivity(db, { ...scope, role: 'member', attention: true }, now)).counts.total, 1);
  for (const input of [{ role: 'owner' }, { role: ['member'] }, { attention: true }, { search: {} }, { search: 'a'.repeat(81) }]) {
    assert.equal(parseActivityQuery(input), null);
  }
});

test('app history deduplicates sessions across restarts without evicting records or exposing device IDs', async t => {
  const db = memory(t);
  const raw = { path: 'users/example/sessions/private-device-id', seenAt: now, login: now - 3000,
    active: true, trusted: false, deviceName: 'Xiaomi Redmi', os: 'Android 14' };
  const logged = sessionEvents(raw, undefined, 'Lê Mai', 'test-key', now);
  assert.equal(logged.length, 1);
  assert.equal(logged[0].action, 'access.untrustedLogin');
  assert.equal(sessionEvents(raw, raw, 'Lê Mai', 'test-key', now).length, 0);
  assert.equal(sessionEvents({ ...raw, login: now - 31 * day }, undefined, 'Lê Mai', 'test-key', now).length, 0);
  assert.equal(sessionEvents({ ...raw, login: now + day }, undefined, 'Lê Mai', 'test-key', now).length, 0);
  const next = sessionEvents({ ...raw, active: false, trusted: true }, raw, 'Lê Mai', 'test-key', now);
  assert.deepEqual(next.map(v => v.action), ['access.sessionEnd', 'access.approveDevice']);
  await appendActivity(db, event);
  await appendActivity(db, logged[0]);
  await appendActivity(db, logged[0]);
  await appendActivity(db, { ...event, recordedAt: now - 2000 });
  const result = await readActivity(db, { ...scope, limit: 2 }, now);
  assert.deepEqual(result.items.map(i => i.id), [1, 3]);
  assert.equal(result.nextBefore, 3);
  const older = await readActivity(db, { ...scope, before: 3 }, now);
  assert.equal(older.items.length, 1);
  assert.equal(older.items[0].status, null);
  assert.equal(older.items[0].outcome, 'accepted');
  assert.equal(older.items[0].name, 'Lê Mai');
  assert.equal(older.items[0].machine, 'Xiaomi Redmi · Android 14');
  assert.ok(!JSON.stringify(older).includes('private-device-id'));
  assert.ok(!JSON.stringify(older).includes(logged[0].sessionKey!));
});

test('Firestore session adapter ignores unrelated collections, missing profiles and last-access pings', async () => {
  let receive: (snap: any) => void = () => assert.fail('no listener');
  let closed = 0;
  const db = { collectionGroup: (name: string) => {
    assert.equal(name, 'sessions');
    return { onSnapshot: (fn: typeof receive) => { receive = fn; return () => closed++; } };
  } };
  const events: ActivityEvent[] = [];
  const journal = createSessionJournal(db as any, async e => { events.push(e); }, 'local-key');
  const snapshot = (docs: any[]) => ({ docChanges: () => docs.map(doc => ({ type: 'added', doc })) });
  journal.profiles(snapshot([{ id: 'one', get: (key: string) => key === 'displayName' ? 'Duy' : false }]) as any);
  const time = Date.now() - 1000;
  const session = (path: string) => ({ ref: { path }, get: (field: string) =>
    ({ lastLogin: { toMillis: () => time }, deviceName: 'Pixel', isActive: true, isTrusted: true } as any)[field] });
  const good = session('users/one/sessions/abc');
  receive(snapshot([good, session('other/one/sessions/x'), session('users/two/sessions/x')]));
  receive(snapshot([good]));
  assert.equal(events.length, 1);
  assert.equal(events[0].actor?.name, 'Duy');
  journal.close();
  assert.equal(closed, 1);
});

test('server log pages filter warnings and errors and only expose the redacted projection', async t => {
  const db = memory(t);
  await exec(db, `CREATE TABLE server_logs(id TEXT PRIMARY KEY, tag TEXT, level TEXT, createdAt INTEGER, message TEXT, rawFormatted TEXT);
    INSERT INTO server_logs VALUES
      ('old','SYSTEM','warn',${now - 8 * day},'expired','expired'),
      ('a','[MQTT]','success',${now - 500},'Ready','private'),
      ('b','[MQTT]','warn',${now - 400},'password=private','hidden'),
      ('c','[ERROR]','error',${now - 300},'Bearer private','hidden'),
      ('d','[FIREBASE]','info',${now},'Resumed','hidden');`);
  const query = parseLogQuery({ days: '7', level: 'attention', limit: '1' })!;
  const first = await readServerLog(db, query, now);
  assert.deepEqual(first.counts, { total: 4, success: 1, error: 1, warn: 1, info: 1 });
  assert.equal(first.items[0].level, 'error');
  const second = await readServerLog(db, { ...query, before: first.nextBefore! }, now);
  assert.equal(second.items[0].tag, 'MQTT');
  assert.equal(second.items[0].level, 'warn');
  assert.equal(second.nextBefore, null);
  assert.doesNotMatch(JSON.stringify([first, second]), /hidden|private|expired/);
  const empty = await readServerLog(db, { ...query, before: 1 }, now);
  assert.equal(empty.items.length, 0);
  assert.deepEqual(empty.counts, first.counts);
  for (const bad of [{ days: '12' }, { before: '-1' }, { limit: '101' }, { level: 'warning' }, { level: ['info'] }, { q: 'x' }]) {
    assert.equal(parseLogQuery(bad), null);
  }
});

test('secret redaction covers historical logs and preserves useful operational messages', () => {
  for (const input of [
    'Bearer example-confidential.jwt.suffix', 'password=confidential', '{"apiKey":"confidential"}',
    'MQTT_PASSWORD: confidential', 'https://confidential.invalid/path', 'name@confidential.test',
    'access_token=confidential', '-----BEGIN PRIVATE KEY-----confidential',
    'ZHENC1:confidential', 'Cookie: confidential', 'user 0912345678 IP 127.0.0.1',
  ]) assert.doesNotMatch(redactLog(input), /confidential|0912345678|127\.0\.0\.1/);
  assert.equal(redactLog('Đang tải lịch từ Firebase'), 'Đang tải lịch từ Firebase');
  assert.equal(redactLog('x '.repeat(1000)).length, 800);
});

test('health only reports real probes and current scheduler ticks', async () => {
  let time = now, reads = 0;
  const probe = createStoreProbe(async () => { reads++; if (reads > 1) throw Error('test'); }, () => time);
  assert.deepEqual(await Promise.all([probe(), probe()]), [{ ok: true, at: now }, { ok: true, at: now }]);
  time += 59_000;
  assert.equal((await probe()).ok, true);
  assert.equal(reads, 1);
  time += 1001;
  assert.equal((await probe()).ok, false);
  assert.equal(reads, 2);
  const timeout = createStoreProbe(() => new Promise(() => {}), () => time, 15);
  assert.equal((await timeout()).ok, false);
  assert.equal(scheduleHealth(null, 60, now), 'starting');
  assert.equal(scheduleHealth(null, 130, now), 'late');
  assert.equal(scheduleHealth(new Date(now - 60_000).toISOString(), 250, now), 'running');
  assert.equal(scheduleHealth(new Date(now - 140_000).toISOString(), 250, now), 'late');
  assert.equal(scheduleHealth('invalid', 250, now), 'late');
});

test('mobile model labels cannot establish an actor or override a trusted sign-in method', () => {
  const user = { role: 'user', authMethod: 'firebase', displayName: 'Hà' } as const;
  assert.equal(describeActor(user, 'Dart/3', undefined, 'Android Xiaomi 14').machine, 'Android Xiaomi 14 · ứng dụng báo');
  for (const model of ['ADMIN', 'Android 123456789012345', 'iOS phone@example.com', 'Android Bad\nHeader', 'Android token=abc']) {
    assert.equal(describeActor(user, 'Dart/3', undefined, model).machine, 'Ứng dụng ZenHome');
  }
  assert.equal(describeActor(undefined, 'node', undefined, 'Android One').machine, 'Node.js');
  assert.equal(describeActor({ role: 'admin' }, 'node', undefined, 'Android One').machine, 'Node.js');
});

test('navigation totals match the alert feeds, including sessions, interruptions and exact time boundaries', async t => {
  const db = memory(t);
  await exec(db, `CREATE TABLE server_logs(id TEXT PRIMARY KEY, tag TEXT, level TEXT, createdAt INTEGER, message TEXT);
    INSERT INTO server_logs VALUES ('a','[API]','warn',${now-day},'check'),('b','[API]','error',${now-day-1},'old');`);
  for (const status of [200, 401, 404, null]) await appendActivity(db, { ...event, status });
  await appendActivity(db, { ...event, action: 'backup.restore' });
  await appendActivity(db, { ...event, status: null, action: 'access.appLogin', actor: { ...member, method: 'session' } });
  await appendActivity(db, { ...event, status: null, action: 'access.untrustedLogin', actor: { ...member, method: 'session' } });
  const totals = await alertTotals(db, 1, now);
  assert.equal(totals.people, 5);
  assert.equal(totals.server, 1);
  assert.equal(totals.people, (await readActivity(db, { ...scope, days: 1, attention: true }, now)).counts.total);
  assert.equal(totals.server, (await readServerLog(db, { ...scope, days: 1, level: 'attention' }, now)).items.length);
});
