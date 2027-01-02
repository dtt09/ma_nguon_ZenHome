import test from 'node:test';
import assert from 'node:assert/strict';
import { parseActivityPage, readAdminActivity, ActivityReadError } from '../src/services/adminActivity';
import { parseServerLogs, readHealth } from '../src/services/operations';

const item = { id: 7, label: 'Gửi lệnh bật thiết bị', status: 202, outcome: 'accepted', recordedAt: 1200, durationMs: 14,
  name: 'Ngọc Lan', role: 'member', machine: 'Android · Chrome', method: 'firebase', target: 'Quạt', attention: false };
const response = { success: true, asOf: 1500, missed: 0, counts: { total: 2, accepted: 2, error: 0, denied: 0 },
  items: [item, { ...item, id: 25, recordedAt: 1000 }], nextBefore: null };

test('new actor fields are validated and delayed app sessions may have a larger row ID', () => {
  const filter = { days: 7, role: 'member' } as const;
  const data = parseActivityPage(response, filter);
  assert.equal(data.items[1].id, 25);
  assert.deepEqual(data.items[0], item);
  for (const change of [{ role: 'admin' }, { machine: {} }, { name: '' }, { method: 'password' }, { attention: 1 }, { target: null }]) {
    assert.throws(() => parseActivityPage({ ...response, items: [{ ...item, ...change }] }, filter), ActivityReadError);
  }
  assert.throws(() => parseActivityPage({ ...response, items: response.items.slice().reverse() }, filter), ActivityReadError);
  assert.throws(() => parseActivityPage(response, { ...filter, attention: true }), ActivityReadError);
});

test('people search sends a same-origin POST without putting names in the URL', async t => {
  t.mock.method(globalThis, 'fetch', async (url: string, init: RequestInit) => {
    assert.equal(url, '/api/v1/system/admin-activity/search');
    assert.equal(init.method, 'POST');
    assert.equal(init.cache, 'no-store');
    assert.equal(init.redirect, 'error');
    assert.deepEqual(JSON.parse(String(init.body)), { days: '7', limit: '25', role: 'member', search: 'Ngọc Lan' });
    return Response.json(response);
  });
  const data = await readAdminActivity('session', { days: 7, role: 'member', search: 'Ngọc Lan' }, new AbortController().signal);
  assert.equal(data.items.length, 2);
});

test('log feed only projects known fields and rejects malformed or unrelated warnings', () => {
  const row = { id: 5, recordedAt: 1200, level: 'warn', tag: 'MQTT', message: 'Thử lại' };
  const page = { success: true, asOf: 1500, counts: { total: 1, warn: 1, error: 0, success: 0, info: 0 },
    items: [{ ...row, rawFormatted: 'private' }], nextBefore: null };
  const q = { days: 7, level: 'attention' } as const;
  assert.deepEqual(parseServerLogs(page, q).items, [row]);
  for (const change of [{ level: 'info' }, { level: 'other' }, { id: -2 }, { message: '' }, { recordedAt: 2000 }]) {
    assert.throws(() => parseServerLogs({ ...page, items: [{ ...row, ...change }] }, q), ActivityReadError);
  }
  assert.throws(() => parseServerLogs({ ...page, nextBefore: 7 }, q), ActivityReadError);
});

test('a failed or invalid health read cannot turn into healthy indicators', async t => {
  const health = { success: true, asOf: 1900, mqtt: true, firestore: { ok: true, at: 1800 }, cron: 'running', lastRun: null, sessions: 'live' };
  let value: any = health;
  t.mock.method(globalThis, 'fetch', async () => Response.json(value));
  const read = () => readHealth('signed', new AbortController().signal);
  assert.equal((await read()).mqtt, true);
  for (const change of [{ mqtt: 1 }, { firestore: {} }, { sessions: 'missing' }, { cron: false }, { lastRun: 'never' }]) {
    value = { ...health, ...change };
    await assert.rejects(read, ActivityReadError);
  }
});
