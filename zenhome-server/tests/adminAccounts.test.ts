import test, { type TestContext } from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { randomUUID } from 'node:crypto';
import { setTimeout as delay } from 'node:timers/promises';
import express, { type RequestHandler } from 'express';
import sqlite3 from 'sqlite3';
import {
  AccountError, createAdminAccounts, isAccountOwner, isTeamToken, permitsTeamRequest, teamRoles,
} from '../server/core/adminAccounts';
import { createAccountAuth } from '../server/middlewares/accountAuth';
import { createAdminActivity } from '../server/middlewares/adminActivity';
import { createAdminAccountsRouter } from '../server/routes/v1/adminAccounts.routes';
import { readActivity } from '../server/core/adminActivity';
import { createTeamReports } from '../server/core/teamReports';

const spec = { username: 'ha.tran', displayName: 'Hà Trần', role: 'monitor' };
const password = randomUUID();
const agent = 'Mozilla/5.0 (Windows NT 10.0) Chrome/108.0 Edg/108.0';
const isError = (status: number) => (e: unknown) => e instanceof AccountError && e.status === status;

function fixture(t: TestContext) {
  const db = new sqlite3.Database(':memory:');
  t.after(() => new Promise<void>((resolve, reject) => db.close(err => err ? reject(err) : resolve())));
  let now = Date.now();
  const store = createAdminAccounts(() => db, () => now);
  const row = async () => (await store.list()).accounts[0];
  async function activate() {
    const created = await store.create(spec);
    const result = await store.login({ username: created.username, password: created.code, newPassword: password }, agent);
    assert.equal(result.changeRequired, false);
    return result;
  }
  async function login() {
    const result = await store.login({ username: spec.username, password }, agent);
    assert.equal(result.changeRequired, false);
    return result;
  }
  return { db, store, row, activate, login, advance: (ms: number) => { now += ms; } };
}

test('only the owner can manage admins, every named role is denied unlisted operations', () => {
  const owner = { role: 'admin', uid: 'admin', authMethod: 'shared' };
  assert.ok(isAccountOwner(owner));
  assert.ok(isAccountOwner({ ...owner, authMethod: 'declared' }));
  for (const authMethod of ['account', 'passkey', 'firebase', 'unknown', undefined]) {
    assert.equal(isAccountOwner({ ...owner, authMethod }), false);
  }
  assert.equal(isAccountOwner({ ...owner, uid: 'staff' }), false);
  for (const role of teamRoles) {
    for (const path of ['system/admin-activity?days=7', 'system/activity-alerts', 'system/server-logs',
      'system/operations-health', 'admin-accounts/me']) assert.ok(permitsTeamRequest(role, 'GET', '/api/v1/' + path));
    assert.ok(permitsTeamRequest(role, 'POST', '/api/v1/system/admin-activity/search'));
    assert.ok(permitsTeamRequest(role, 'POST', '/api/v1/auth/logout'));
    assert.ok(permitsTeamRequest(role, 'POST', '/api/v1/admin-accounts/password'));
    for (const path of ['admin-accounts', 'system/dashboard', 'auth/passkey/list', 'devices',
      'backup/download/sample', 'backup/restore/sample', 'admin-accounts/reports/a/b', 'admin-accounts/reports/%2F', 'new-route']) {
      for (const method of ['GET', 'POST', 'DELETE', 'PATCH']) {
        assert.equal(permitsTeamRequest(role, method, '/api/v1/' + path), false);
      }
    }
    assert.equal(permitsTeamRequest(role, 'GET', '/api/node-server/state'), false);
    assert.equal(permitsTeamRequest(role, 'PATCH', '/api/v1/admin-accounts/reports/A_0'), role !== 'monitor');
    assert.equal(permitsTeamRequest(role, 'POST', '/api/v1/backup/trigger'), role === 'operations');
    assert.equal(permitsTeamRequest(role, 'GET', '/api/v1/backup/preview/sample.json'), role === 'operations');
    assert.equal(permitsTeamRequest(role, 'GET', '/api/v1/backup/list'), role === 'operations');
  }
});

test('activation, login, session list and persisted credentials expose no reusable secrets', async t => {
  const { store, db, row } = fixture(t);
  for (const username of ['admin', 'a', 'test@example.org', '000', 'a'.repeat(24)]) {
    await assert.rejects(store.create({ ...spec, username }), isError(400));
  }
  await assert.rejects(store.create({ ...spec, role: 'owner' }), isError(400));
  await assert.rejects(store.create({ ...spec, displayName: 'mail@example.org' }), isError(400));
  const created = await store.create({ ...spec, username: ' HA.TRAN ' });
  assert.equal(created.username, spec.username);
  await assert.rejects(store.create(spec), isError(409));
  const attempt = { username: spec.username, password: created.code };
  assert.deepEqual(await store.login(attempt), { changeRequired: true });
  assert.equal((await row()).sessions.length, 0);
  await assert.rejects(store.login({ ...attempt, newPassword: 'too short' }), isError(400));
  const activated = await store.login({ ...attempt, newPassword: password }, agent);
  assert.equal(activated.changeRequired, false);
  await assert.rejects(store.login(attempt), isError(401));
  assert.equal((await store.lookup(activated.token))?.username, spec.username);
  const account = await row();
  assert.equal(account.activationUntil, null);
  assert.equal(account.sessions[0].machine, 'Windows · Edge');
  assert.equal(account.sessions[0].expiresAt - account.sessions[0].createdAt, 15 * 60_000);
  assert.doesNotMatch(JSON.stringify(account), /salt|passwordHash|tokenHash|zha1_/);
  const rows = await new Promise<unknown[]>((resolve, reject) => db.all(
    'SELECT * FROM admin_accounts JOIN admin_sessions ON accountId = admin_accounts.id', (err, result) => err ? reject(err) : resolve(result)));
  for (const sensitive of [activated.token, created.code, password, agent]) assert.ok(!JSON.stringify(rows).includes(sensitive));
  const restarted = createAdminAccounts(() => db);
  assert.equal((await restarted.lookup(activated.token))?.id, created.id);
  await restarted.logout(activated.token);
  assert.equal(await store.lookup(activated.token), null);
});

test('simultaneous activation consumes the code once and expires private sessions precisely', async t => {
  const { store, row, advance } = fixture(t);
  const created = await store.create(spec);
  const attempt = { username: spec.username, password: created.code, newPassword: password };
  const pair = await Promise.allSettled([store.login(attempt), store.login(attempt)]);
  assert.equal(pair.filter(r => r.status === 'fulfilled').length, 1);
  assert.equal((await row()).sessions.length, 1);
  const result = pair.find(r => r.status === 'fulfilled');
  assert.ok(result?.status === 'fulfilled' && !result.value.changeRequired);
  advance(15 * 60_000);
  assert.equal(await store.lookup(result.value.token), null);
  assert.equal((await row()).sessions.length, 0);
  const reset = await store.update(created.id, { operation: 'reset', version: (await row()).version });
  assert.ok('code' in reset && reset.code);
  await assert.rejects(store.login({ username: created.username, password }), isError(401));
  advance(24 * 60 * 60_000);
  await assert.rejects(store.login({ ...attempt, password: reset.code }), isError(401));
});

test('targeted revoke keeps other sessions, account changes invalidate all and stale requests fail', async t => {
  const { store, row, activate, login } = fixture(t);
  const one = await activate(), two = await login();
  const id = one.account.id, version = (await row()).version;
  const sessionId = (await store.lookup(one.token))!.sessionId;
  const other = await store.create({ ...spec, username: 'huy.ngo' });
  await assert.rejects(store.update(other.id, { version: 1, operation: 'revokeSession', sessionId }), isError(409));
  assert.ok(await store.lookup(one.token));
  await store.update(id, { operation: 'revokeSession', sessionId, version });
  assert.equal(await store.lookup(one.token), null);
  assert.ok(await store.lookup(two.token));
  await store.update(id, { operation: 'edit', version, displayName: 'An Hà', role: 'support' });
  assert.equal(await store.lookup(two.token), null);
  await assert.rejects(store.update(id, { version, operation: 'lock' }), isError(409));
  const support = await login();
  assert.equal(support.account.role, 'support');
  await store.update(id, { operation: 'lock', version: (await row()).version });
  assert.equal(await store.lookup(support.token), null);
  await assert.rejects(login(), isError(401));
  await store.update(id, { operation: 'unlock', version: (await row()).version });
  assert.equal(await store.lookup(support.token), null);
  const again = await login();
  await store.update(id, { operation: 'revokeAll', version: (await row()).version });
  assert.equal(await store.lookup(again.token), null);
});

test('changing password verifies the current password and closes every active session', async t => {
  const { store, row, activate, login } = fixture(t);
  const one = await activate(), two = await login();
  const next = randomUUID();
  await assert.rejects(store.changePassword(one.token, { password: next, newPassword: password }), isError(400));
  assert.equal((await row()).sessions.length, 2);
  await store.changePassword(one.token, { password, newPassword: next });
  assert.equal(await store.lookup(one.token), null);
  assert.equal(await store.lookup(two.token), null);
  await assert.rejects(login(), isError(401));
  assert.equal((await store.login({ username: one.account.username, password: next })).changeRequired, false);
});

test('HTTP enforces owner and role, audits named actors and never logs passwords, tokens or codes', async t => {
  const { db, store } = fixture(t);
  const history = createAdminActivity(() => db);
  const accountAuth = createAccountAuth(store, history.record);
  const app = express();
  app.use(express.json());
  const authorize: RequestHandler = (req, res, next) => {
    const token = (req.get('authorization') || '').slice(7);
    if (isTeamToken(token)) return accountAuth(token, req, res, next);
    if (!['owner', 'key'].includes(token)) return res.sendStatus(401);
    req.user = { uid: 'admin', role: 'admin', authMethod: token === 'owner' ? 'shared' : 'passkey' };
    next();
  };
  const path = '/api/v1/admin-accounts';
  const reports = { read: async () => [], update: async () => {} };
  app.use(path, createAdminAccountsRouter({ store, authorize, reports, observe: history.observe }));
  const server = app.listen(0, '127.0.0.1');
  t.after(() => { server.closeAllConnections(); server.close(); });
  await once(server, 'listening');
  const address = server.address();
  assert.ok(address && typeof address !== 'string');
  const port = address.port;
  async function call(url: string, token = '', method = 'GET', data?: unknown) {
    return fetch('http://127.0.0.1:' + port + path + url, {
      method, signal: AbortSignal.timeout(10_000), redirect: 'error', body: data === undefined ? undefined : JSON.stringify(data),
      headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token, 'User-Agent': agent },
    });
  }
  assert.equal((await call('')).status, 401);
  assert.equal((await call('', 'key')).status, 403);
  const created = await call('', 'owner', 'POST', spec);
  assert.equal(created.status, 201);
  assert.match(created.headers.get('cache-control')!, /no-store/);
  const { id, code } = await created.json() as any;
  const attempt = { username: spec.username, password: code, machineName: 'Quầy số 2' };
  assert.deepEqual(await (await call('/login', '', 'POST', attempt)).json(), { success: true, changeRequired: true });
  const signed = await (await call('/login', '', 'POST', { ...attempt, newPassword: password })).json() as any;
  assert.ok(isTeamToken(signed.token));
  assert.match(signed.sessionRef, /^[A-F0-9]{8}$/);
  assert.equal((await (await call('/me', signed.token)).json() as any).sessionRef, signed.sessionRef);
  assert.equal((await call('/me', signed.token)).status, 200);
  assert.equal((await call('', signed.token)).status, 403);
  assert.equal((await call('/reports', signed.token)).status, 403);
  const version = ((await (await call('', 'owner')).json() as any).accounts[0]).version;
  const edit = { operation: 'edit', version, role: 'support', displayName: spec.displayName };
  assert.equal((await call('/' + id, signed.token, 'PATCH', edit)).status, 403);
  assert.equal((await call('/' + id, 'owner', 'PATCH', edit)).status, 200);
  assert.equal((await call('/me', signed.token)).status, 401);
  const again = await (await call('/login', '', 'POST', { username: spec.username, password })).json() as any;
  assert.equal((await call('/reports', again.token)).status, 200);
  assert.equal((await call('/reports/report_1', again.token, 'PATCH', { status: 'resolved' })).status, 200);
  await delay(60);
  const journal = await readActivity(db, { days: 1, limit: 25 });
  assert.ok(journal.items.some(item => item.method === 'account' && item.name === 'Hà Trần · ha.tran' && item.machine === 'Windows · Edge · “Quầy số 2”'));
  assert.ok(journal.items.some(item => item.target === spec.username + ' · Giám sát → Hỗ trợ' && item.attention));
  assert.ok(journal.items.some(item => item.outcome === 'denied' && item.method === 'account'));
  assert.equal(journal.items.filter(item => item.label === 'Đăng nhập tài khoản admin').length, 1);
  for (const sensitive of [code, password, signed.token, again.token]) assert.ok(!JSON.stringify(journal).includes(sensitive));
});

test('support projects only necessary fields, redacts content and uses conditional status changes', async () => {
  const raw = { title: 'Mất kết nối', description: 'Liên hệ ha@example.org hoặc 0912345678', status: 'open',
    createdAt: { toMillis: () => 123456 }, contactInfo: 'private', authorName: 'private', userId: 'private', raw: { secret: 'private' } };
  let changed = 0, invalidated = 0;
  const query = {
    orderBy: () => query, limit: () => query, select: () => query, doc: () => ({}),
    get: async () => ({ docs: [{ id: 'report_1', data: () => raw }] }),
  };
  const db = { collection: () => query, runTransaction: async (callback: any) => callback({
    get: async () => ({ exists: true, get: () => raw.status }),
    update: (_ref: unknown, data: object) => { assert.deepEqual(data, { status: 'resolved' }); changed++; },
  }) };
  const reports = createTeamReports(db as any, () => invalidated++);
  const items = await reports.read();
  assert.equal(items[0].createdAt, 123456);
  assert.doesNotMatch(JSON.stringify(items), /private|0912345678|ha@example.org|contactInfo|authorName|userId/);
  await assert.rejects(reports.update('report_1', { expected: 'investigating', status: 'resolved' }), isError(409));
  await assert.rejects(reports.update('bad/id', { expected: 'open', status: 'resolved' }), isError(400));
  await reports.update('report_1', { expected: 'open', status: 'resolved' });
  assert.equal(changed, 1);
  assert.equal(invalidated, 1);
});
