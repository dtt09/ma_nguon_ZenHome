import test, { type TestContext } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import sqlite3 from 'sqlite3';
import {
  appendActivity, parseActivityQuery, prepareActivity, pruneActivity, readActivity, type ActivityEvent,
} from '../server/core/adminActivity';

const day = 86_400_000;
const now = 1_820_000_000_000;
const latest = { days: 7, limit: 25 } as const;
const sample: ActivityEvent = { action: 'access.login', status: 200, recordedAt: now, durationMs: 6 };

function close(db: sqlite3.Database) {
  return new Promise<void>((resolve, reject) => db.close(err => err ? reject(err) : resolve()));
}

function memory(t: TestContext) {
  const db = new sqlite3.Database(':memory:');
  t.after(() => close(db));
  return db;
}

function exec(db: sqlite3.Database, sql: string) {
  return new Promise<void>((resolve, reject) => db.exec(sql, err => err ? reject(err) : resolve()));
}

function all(db: sqlite3.Database, sql: string) {
  return new Promise<unknown[]>((resolve, reject) => db.all(sql, (err, rows) => err ? reject(err) : resolve(rows)));
}

test('activity filters are explicit and bounded, including duplicate query values', () => {
  assert.deepEqual(parseActivityQuery({}), { ...latest, before: undefined, group: undefined, outcome: undefined });
  assert.deepEqual(parseActivityQuery({ days: '1', limit: '100', group: 'access', before: '22', outcome: 'denied' }),
    { days: 1, limit: 100, group: 'access', before: 22, outcome: 'denied' });
  for (const invalid of [
    { days: '2' }, { days: ['7', '30'] }, { outcome: 'ok' }, { group: 'other' }, { group: ['system'] },
    { limit: '0' }, { limit: '101' }, { limit: '2.5' }, { before: '0' }, { before: '9007199254740992' },
    { before: '45x' }, { before: '-1' }, { limit: '01' }, { before: ['1', '2'] }, { filter: 'all' },
  ]) assert.equal(parseActivityQuery(invalid), null);
});

test('empty database, concurrent first use and ordering by id at identical timestamps', async t => {
  const db = memory(t);
  const empty = await readActivity(db, latest, now);
  assert.deepEqual(empty, { asOf: now, items: [], nextBefore: null, counts: { total: 0, accepted: 0, denied: 0, error: 0 } });
  const other = memory(t);
  await Promise.all([200, 202, 401, 403, 429, 409, 500, null].map(status => appendActivity(other, { ...sample, status })));
  const page = await readActivity(other, { ...latest, limit: 3 }, now);
  assert.deepEqual(page.counts, { total: 8, accepted: 2, denied: 3, error: 3 });
  assert.deepEqual(page.items.map(item => item.id), [8, 7, 6]);
  assert.equal(page.nextBefore, 6);
  await appendActivity(other, sample);
  const next = await readActivity(other, { ...latest, before: page.nextBefore! }, now);
  assert.deepEqual(next.items.map(item => item.id), [5, 4, 3, 2, 1]);
  assert.equal(next.nextBefore, null);
  assert.equal(next.counts.total, 9);
  const exact = await readActivity(other, { ...latest, limit: 3, outcome: 'denied' }, now);
  assert.equal(exact.items.length, 3);
  assert.equal(exact.nextBefore, null);
});

test('totals honor group and time before filtering outcome and cursor', async t => {
  const db = memory(t);
  await appendActivity(db, { ...sample, recordedAt: now - day - 1 });
  await appendActivity(db, { ...sample, recordedAt: now - day, status: 401 });
  await appendActivity(db, { ...sample, action: 'backup.create' });
  await appendActivity(db, { ...sample, status: null });
  const access = { days: 1, limit: 10, group: 'access' } as const;
  const result = await readActivity(db, { ...access, outcome: 'accepted' }, now);
  assert.deepEqual(result.items, []);
  assert.deepEqual(result.counts, { total: 2, accepted: 0, denied: 1, error: 1 });
  const errors = await readActivity(db, { ...access, outcome: 'error' }, now);
  assert.equal(errors.items[0].status, null);
  assert.equal(errors.items[0].label, 'Đăng nhập bằng mã quản trị');
  assert.deepEqual((await readActivity(db, { ...access, before: 1 }, now)).counts, result.counts);
  assert.equal((await readActivity(db, { ...latest, group: 'backup' }, now)).items.length, 1);
  assert.equal((await readActivity(db, latest, now)).items.length, 4);
});

test('only allowlisted action codes and fixed event fields reach disk or UI', async t => {
  const db = memory(t);
  const sentinel = 'private-fixture-value';
  await assert.rejects(appendActivity(db, { ...sample, action: sentinel } as unknown as ActivityEvent));
  await assert.rejects(appendActivity(db, { ...sample, action: 'constructor' } as unknown as ActivityEvent));
  await appendActivity(db, { ...sample, payload: sentinel, user: sentinel } as ActivityEvent);
  const rows = await all(db, 'SELECT * FROM admin_activity');
  assert.deepEqual(rows, [{ id: 1, ...sample, actorName: null, actorRole: null, machine: null, method: null,
    target: null, sessionKey: null, searchText: 'dang nhap bang ma quan tri' }]);
  assert.equal(JSON.stringify(rows).includes(sentinel), false);
  await exec(db, `UPDATE admin_activity SET action = '${sentinel}'`);
  const page = await readActivity(db, latest, now);
  assert.equal(page.items[0].label, 'Thao tác quản trị');
  assert.equal(JSON.stringify(page).includes(sentinel), false);
});

test('records persist across restart independently of the transient server log', async t => {
  const dir = await mkdtemp(join(tmpdir(), 'zenhome-activity-'));
  t.after(() => rm(dir, { recursive: true, force: true }));
  const file = join(dir, 'test.sqlite');
  const db = new sqlite3.Database(file);
  try {
    await exec(db, 'CREATE TABLE server_logs (message TEXT);');
    await appendActivity(db, sample);
    await exec(db, 'DELETE FROM server_logs;');
  } finally {
    await close(db);
  }
  const reopened = new sqlite3.Database(file);
  try {
    const result = await readActivity(reopened, latest, now);
    assert.equal(result.items.length, 1);
    assert.equal(result.items[0].id, 1);
    assert.equal(result.items[0].durationMs, 6);
  } finally {
    await close(reopened);
  }
});

test('expiry runs on insertion and idle maintenance, retaining the exact 30-day boundary', async t => {
  const db = memory(t);
  await appendActivity(db, { ...sample, recordedAt: now - 30 * day - 1 });
  await appendActivity(db, { ...sample, recordedAt: now - 30 * day });
  await appendActivity(db, sample);
  assert.deepEqual(await all(db, 'SELECT id FROM admin_activity ORDER BY id'), [{ id: 2 }, { id: 3 }]);
  await pruneActivity(db, now + 1);
  assert.deepEqual(await all(db, 'SELECT id FROM admin_activity'), [{ id: 3 }]);
  await pruneActivity(db, now + 31 * day);
  assert.deepEqual(await all(db, 'SELECT id FROM admin_activity'), []);
});

test('SQLite retains at most the last 10,000 events without recycling cursor ids', async t => {
  const db = memory(t);
  await prepareActivity(db);
  await exec(db, `WITH RECURSIVE ids(n) AS (VALUES(1) UNION ALL SELECT n+1 FROM ids WHERE n < 10005)
    INSERT INTO admin_activity (action, recordedAt, status, durationMs)
    SELECT 'access.login', ${now}, 200, 3 FROM ids;`);
  const page = await readActivity(db, latest, now);
  assert.equal(page.counts.total, 10000);
  assert.equal(page.items[0].id, 10005);
  assert.deepEqual(await all(db, 'SELECT min(id) AS first FROM admin_activity'), [{ first: 6 }]);
});
