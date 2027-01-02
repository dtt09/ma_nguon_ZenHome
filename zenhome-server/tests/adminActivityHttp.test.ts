import test, { type TestContext } from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { randomUUID } from 'node:crypto';
import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { setTimeout as delay } from 'node:timers/promises';
import express from 'express';
import sqlite3 from 'sqlite3';
import { createAdminActivity, legacyAction } from '../server/middlewares/adminActivity';
import { createBackupTransfers } from '../server/routes/backupTransfers';
import { inspectBackup } from '../server/core/backupSnapshot';

const key = randomUUID();
const path = '/api/v1/system/admin-activity';
const privateValue = 'private-fixture-only';
// No server worker, external database, account or broker is used by this test process.
process.env.ADMIN_API_SECRET = key;
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:1';
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:1';
const { requireAdminAuth } = await import('../server/middlewares/auth');

async function fixture(t: TestContext) {
  const db = new sqlite3.Database(':memory:');
  let available = true;
  const activity = createAdminActivity(() => {
    if (!available) throw new Error(privateValue);
    return db;
  });
  const app = express();
  app.use(express.json());
  app.get(path, requireAdminAuth, activity.list);
  app.post('/action', activity.observe(legacyAction), requireAdminAuth, (_req, res) => res.sendStatus(202));
  app.post('/interrupted', activity.observe('backup.create'), (_req, res) => res.destroy());
  const server = app.listen(0, '127.0.0.1');
  t.after(async () => {
    server.closeAllConnections();
    await new Promise<void>(resolve => server.close(() => resolve()));
    await activity.flush();
    await new Promise<void>((resolve, reject) => db.close(err => err ? reject(err) : resolve()));
  });
  await once(server, 'listening');
  const address = server.address();
  assert.ok(address && typeof address !== 'string');
  const origin = 'http://127.0.0.1:' + address.port;
  function request(url: string, method = 'GET', signed: boolean | string = true, body?: unknown) {
    const credential = signed === true ? key : signed;
    return fetch(origin + url, {
      method, headers: {
        Connection: 'close', 'Content-Type': 'application/json', ...(credential ? { Authorization: 'Bearer ' + credential } : {}),
      },
      redirect: 'error', signal: AbortSignal.timeout(4000), body: body === undefined ? undefined : JSON.stringify(body),
    });
  }
  async function waitFor(count: number) {
    for (let i = 0; i < 60; i++) {
      const page = await (await request(path)).json() as any;
      if (page.counts?.total >= count) return page;
      await delay(10);
    }
    assert.fail('Timed out waiting for activity writes');
  }
  return { app, request, activity, waitFor, setAvailable(value: boolean) { available = value; } };
}

test('authorized no-store history, denied login, ignored polls, no raw headers or body', async t => {
  const { request, waitFor } = await fixture(t);
  const denied = await request(path, 'GET', false);
  assert.equal(denied.status, 401);
  assert.match(denied.headers.get('cache-control')!, /no-store/);
  assert.equal((await request(path + '?limit=5&limit=6')).status, 400);
  const details = { action: 'verify_admin', password: privateValue, email: privateValue, payload: { topic: privateValue } };
  assert.equal((await request('/action', 'POST', false, details)).status, 401);
  assert.equal((await request('/action', 'POST', true, details)).status, 202);
  await request('/action', 'POST', true, { action: 'check_auth' });
  await request('/action', 'POST', true, { action: privateValue });
  const page = await waitFor(2);
  assert.deepEqual(page.counts, { total: 2, accepted: 1, denied: 1, error: 0 });
  assert.equal(page.missed, 0);
  assert.equal(JSON.stringify(page).includes(key), false);
  assert.equal(JSON.stringify(page).includes(privateValue), false);
  const filtered = await request(path + '?outcome=denied&group=access');
  assert.match(filtered.headers.get('cache-control')!, /no-store/);
  const data = await filtered.json() as any;
  assert.equal(data.items.length, 1);
  assert.equal(data.items[0].status, 401);
  assert.equal(data.items[0].label, 'Đăng nhập bằng mã quản trị');
});

test('closing the connection early results in one interrupted event', async t => {
  const { request, waitFor } = await fixture(t);
  await assert.rejects(request('/interrupted', 'POST'));
  const page = await waitFor(1);
  assert.equal(page.items.length, 1);
  assert.equal(page.items[0].outcome, 'error');
  assert.equal(page.items[0].status, null);
});

test('a regular member cannot read history or access the SQLite store', async t => {
  const { db, getAuth } = await import('../server/core/firebase');
  t.mock.method(getAuth(), 'verifyIdToken', async () => ({ uid: 'fixture-member', exp: 2_000_000_000 }));
  t.mock.method(db, 'collection', (name: string) => {
    if (name === 'membership_identities') return { doc: () => ({ get: async () => ({ exists: false }) }) };
    assert.equal(name, 'users');
    return { where: () => ({ get: async () => ({ docs: [] }) }) };
  });
  const { request, setAvailable } = await fixture(t);
  setAvailable(false);
  // A store read would return 503. The role guard must finish the request first.
  const denied = await request(path, 'GET', 'fixture-member-session');
  assert.equal(denied.status, 403);
  assert.match(denied.headers.get('cache-control')!, /no-store/);
});

test('a missing store leaves the original response intact and reports missed events on recovery', async t => {
  const warning = t.mock.method(console, 'warn', () => {});
  const { request, setAvailable } = await fixture(t);
  setAvailable(false);
  assert.equal((await request('/action', 'POST', true, { action: 'clear_logs' })).status, 202);
  const failed = await request(path);
  assert.equal(failed.status, 503);
  assert.equal((await failed.text()).includes(privateValue), false);
  setAvailable(true);
  const page = await (await request(path)).json() as any;
  assert.equal(page.missed, 1);
  assert.equal(warning.mock.callCount(), 1);
  assert.ok(!JSON.stringify(warning.mock.calls[0].arguments).includes(privateValue));
  assert.equal(page.counts.total, 0);
});

test('both backup APIs work before any list call, require admin, record one result and hide error details', async t => {
  const { app, request, waitFor, activity } = await fixture(t);
  const dir = await mkdtemp(join(tmpdir(), '.zenhome-transfers-'));
  t.after(() => rm(dir, { recursive: true, force: true }));
  const file = join(dir, 'fixture.json');
  await writeFile(file, '{"sample":true}');
  const restored: string[] = [];
  const routes = createBackupTransfers({
    authorize: requireAdminAuth, observe: activity.observe, limitRestore: (_req, _res, next) => next(),
    fileFor: id => id === 'fixture' ? file : null,
    preview: async () => { throw new Error('unexpected preview'); },
    restore: async id => {
      if (id !== 'fixture') throw new Error(privateValue);
      restored.push(id);
      return { success: true, restoredDocuments: 1 };
    },
  });
  for (const base of ['/api/v1/backup', '/api/backup-server']) {
    app.use(base, routes);
    assert.equal((await request(base + '/restore/fixture', 'POST', false)).status, 401);
    assert.equal((await request(base + '/download/fixture', 'GET', false)).status, 401);
    const fileResponse = await request(base + '/download/fixture');
    assert.match(fileResponse.headers.get('cache-control')!, /no-store/);
    assert.deepEqual(await fileResponse.json(), { sample: true });
    assert.equal((await request(base + '/download/missing')).status, 404);
    assert.equal((await request(base + '/restore/fixture', 'POST')).status, 200);
    const failed = await request(base + '/restore/missing', 'POST');
    assert.equal(failed.status, 500);
    assert.equal((await failed.text()).includes(privateValue), false);
  }
  assert.deepEqual(restored, ['fixture', 'fixture']);
  const page = await waitFor(8);
  assert.deepEqual(page.counts, { total: 8, accepted: 4, denied: 0, error: 4 });
  assert.ok(page.items.every((item: any) => item.label === 'Tải bản sao lưu' || item.label === 'Khôi phục dữ liệu'));
});

test('preview is read-only, changed revisions and concurrent restores cannot start writes', async t => {
  const { app, request, activity, waitFor } = await fixture(t);
  const id = 'sample';
  const snapshot = {
    backupId: id, createdAt: '2027-01-01T01:00:00.000Z', totalDocuments: 1,
    data: { users: [{ id: 'profile', uid: 'owner', email: privateValue, subcollections: {} }], server_schedules: [], server_timers: [] },
  };
  let raw = Buffer.from(JSON.stringify(snapshot));
  let writes = 0;
  let unlock!: () => void;
  let ready!: () => void;
  const started = new Promise<void>(resolve => { ready = resolve; });
  const unlocked = new Promise<void>(resolve => { unlock = resolve; });
  const routes = createBackupTransfers({
    authorize: requireAdminAuth, observe: activity.observe, limitRestore: (_req, _res, next) => next(),
    fileFor: () => null, preview: async key => inspectBackup(raw, key).preview,
    restore: async (key, revision) => {
      inspectBackup(raw, key, revision);
      writes++;
      ready();
      await unlocked;
      return { success: true, restoredDocuments: 1, skippedDocuments: 0 };
    },
  });
  app.use('/v1', routes);
  app.use('/legacy', routes);
  assert.equal((await request('/v1/preview/sample', 'GET', false)).status, 401);
  const response = await request('/v1/preview/sample');
  assert.match(response.headers.get('cache-control')!, /no-store/);
  const result = await response.json() as any;
  assert.ok(result.success);
  assert.equal(JSON.stringify(result).includes(privateValue), false);
  assert.equal(writes, 0);
  const restore = (revision: unknown) => request('/v1/restore/sample', 'POST', true, { revision });
  assert.equal((await restore(null)).status, 400);
  raw = Buffer.from(JSON.stringify(snapshot, null, 2));
  assert.equal((await restore(result.preview.revision)).status, 409);
  assert.equal(writes, 0);
  const current = await (await request('/legacy/preview/sample')).json() as any;
  const active = restore(current.preview.revision);
  try {
    await Promise.race([started, active.then(() => assert.fail('restore did not start'))]);
    assert.equal((await request('/legacy/restore/sample', 'POST', true, { revision: current.preview.revision })).status, 423);
    assert.equal(writes, 1);
  } finally {
    unlock();
  }
  assert.equal((await active).status, 200);
  raw = Buffer.from('invalid');
  assert.equal((await request('/v1/preview/sample')).status, 422);
  assert.equal(writes, 1);
  const history = await waitFor(7);
  assert.equal(history.items.filter((event: any) => event.label === 'Kiểm tra bản sao lưu').length, 3);
});
