import test, { type TestContext } from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { randomUUID } from 'node:crypto';
import express, { type RequestHandler } from 'express';
import sqlite3 from 'sqlite3';
import { createStepUp, requirement, READ_WINDOW_MS, CHALLENGE_MS, APPROVAL_MS } from '../server/core/stepUp';
import { createAdminAccounts, permitsTeamRequest, AccountError } from '../server/core/adminAccounts';
import { createAccountAuth } from '../server/middlewares/accountAuth';
import { createAdminActivity } from '../server/middlewares/adminActivity';
import { createAdminAccountsRouter } from '../server/routes/v1/adminAccounts.routes';
import { readActivity, type ActivityEvent } from '../server/core/adminActivity';
import { gitEvents, supervisorEvents, createDeploymentJournal } from '../server/core/deploymentHistory';

const first = randomUUID(), second = randomUUID(), secret = randomUUID();
const path = '/api/v1/admin-accounts';
const confirm = '/api/v1/auth/confirm';
const spec = { username: 'binh.le', displayName: 'Lê Bình', role: 'operations' };
const failed = (status: number) => (err: unknown) => err instanceof AccountError && err.status === status;
const agent = 'Mozilla/5.0 (Windows NT 10.0) Chrome/120.0 Edg/120.0';
function memory(t: TestContext, beforeClose: () => Promise<void> = () => Promise.resolve()) {
  const db = new sqlite3.Database(':memory:');
  t.after(async () => {
    await beforeClose();
    await new Promise<void>((resolve, reject) => db.close(err => err ? reject(err) : resolve()));
  });
  return db;
}

async function appFixture(t: TestContext) {
  let now = Date.now(), writes = 0;
  let drain = () => Promise.resolve();
  const db = memory(t, () => drain());
  const accounts = createAdminAccounts(() => db, () => now);
  const audit = createAdminActivity(() => db);
  drain = audit.flush;
  const accountAuth = createAccountAuth(accounts, audit.record);
  const authAt = now;
  const events: ActivityEvent[] = [];
  const gate = createStepUp({
    now: () => now, rpId: () => 'fixture.local',
    record: async event => { events.push(event); },
    verify: async (req, mode, nonce) => {
      if (mode === 'passkey') return req.body?.response === nonce && req.user?.passkeyId === 'fixture-id';
      if (mode === 'account') return accounts.verifyPassword(req.authToken!, req.body?.password);
      return req.body?.password === secret;
    },
  });
  const authorize: RequestHandler = async (req, res, next) => {
    const token = req.get('Authorization')?.slice(7) ?? '';
    if (token.startsWith('zha1_')) {
      await accountAuth(token, req, res, () => { gate.guard(req, res, next); }); return;
    }
    if (![first, second, 'passkey-fixture'].includes(token)) { res.sendStatus(401); return; }
    req.user = { role: 'admin', uid: 'admin', authenticatedAt: authAt,
      ...(token === 'passkey-fixture' ? { authMethod: 'passkey' as const, passkeyId: 'fixture-id' } : { authMethod: 'shared' as const }) };
    req.authToken = token;
    await gate.guard(req, res, next);
  };
  const app = express();
  app.use(express.json());
  app.post(confirm, audit.observe('access.confirm'), authorize, gate.confirm);
  app.use(path, createAdminAccountsRouter({ store: accounts, authorize, observe: audit.observe,
    reports: { read: async () => [], update: async () => { writes++; } } }));
  for (const base of ['/api/backup-server', '/api/v1/backup']) {
    app.get(base + '/download/:id', authorize, (_req, res) => { writes++; res.sendStatus(200); });
    app.post(base + '/restore/:id', authorize, (_req, res) => { writes++; res.sendStatus(200); });
  }
  app.get('/api/v1/system/dashboard-sync', authorize, (_req, res) => res.sendStatus(200));
  app.post('/api/v1/system/new-operation', authorize, (_req, res) => { writes++; res.sendStatus(200); });
  app.post('/api/node-server/action', authorize, (_req, res) => { writes++; res.sendStatus(200); });
  const server = app.listen(0, '127.0.0.1');
  t.after(() => { server.closeAllConnections(); server.close(); });
  await once(server, 'listening');
  const addr = server.address();
  assert.ok(addr && typeof addr !== 'string');
  const origin = 'http://127.0.0.1:' + addr.port;
  async function send(url: string, method = 'GET', data?: unknown, token = first, proof?: string) {
    const response = await fetch(origin + url, {
      method, headers: { 'Content-Type': 'application/json', 'User-Agent': agent, Connection: 'close',
        Authorization: 'Bearer ' + token, ...(proof && { 'X-ZenHome-Approval': proof }) },
      body: data === undefined ? undefined : JSON.stringify(data), redirect: 'error', signal: AbortSignal.timeout(12_000),
    });
    return { status: response.status, data: await response.json().catch(() => null) as any, cache: response.headers.get('cache-control') };
  }
  const approve = async (challenge: string, token = first, password = secret) =>
    send(confirm, 'POST', { challenge, password }, token);
  return { db, accounts, send, approve, gate, events, audit, writes: () => writes, advance: (ms: number) => { now += ms; } };
}

test('detailed backup status and administration reads require a fresh login, liveness counts stay lightweight', () => {
  const rule = (path: string) => requirement({ originalUrl: path, method: 'GET' } as express.Request);
  for (const path of ['/api/v1/backup/status', '/api/backup-server/status', '/api/v1/system/admin-activity?group=security']) {
    assert.equal(rule(path)?.scope, 'read');
  }
  for (const path of ['/api/v1/admin-accounts/me', '/api/v1/system/operations-health', '/api/v1/system/activity-alerts']) {
    assert.equal(rule(path), null);
  }
});

test('the 5-minute read window is session-specific, fixed, and does not authorize writes', async t => {
  const { send, approve, advance, events, gate } = await appFixture(t);
  for (let i = 0; i < 3; i++) assert.equal((await send(path)).status, 200);
  assert.equal(events.filter(e => e.action === 'query.admins').length, 1);
  advance(READ_WINDOW_MS - 1);
  assert.equal((await send(path)).status, 200);
  advance(1);
  const challenge = await send(path);
  assert.equal(challenge.status, 428);
  assert.equal(challenge.data.mode, 'master');
  assert.equal(challenge.data.scope, 'read');
  assert.match(challenge.cache!, /no-store/);
  assert.equal((await approve(challenge.data.challenge, second)).status, 409);
  const ok = await approve(challenge.data.challenge);
  assert.equal(ok.status, 200);
  assert.equal(ok.data.approval, undefined);
  assert.equal((await send(path)).status, 200);
  assert.equal((await send(path, 'GET', undefined, second)).status, 428);
  assert.equal((await send(path, 'POST', spec)).status, 428);
  gate.forget(first);
  assert.equal((await send(path)).status, 428);
});

test('one-use approval is bound to URL, method, session and exact JSON, including legacy endpoints', async t => {
  const { send, approve, writes, advance } = await appFixture(t);
  const restore = '/api/v1/backup/restore/rev1';
  const body = { revision: 'mock-revision' };
  for (const url of ['/api/v1/backup/download/a', '/api/backup-server/download/a']) {
    const query = await send(url);
    assert.equal(query.status, 428);
    assert.equal(query.data.scope, 'once');
  }
  for (const url of [restore, '/api/backup-server/restore/a', '/api/v1/system/new-operation', '/api/node-server/action']) {
    assert.equal((await send(url, 'POST', body)).status, 428);
  }
  assert.equal(writes(), 0);
  const getProof = async () => {
    const step = (await send(restore, 'POST', body)).data;
    const result = await approve(step.challenge);
    assert.equal(result.status, 200);
    assert.equal((await approve(step.challenge)).status, 409);
    return result.data.approval;
  };
  const proof = await getProof();
  assert.equal((await send(restore, 'POST', body, second, proof)).status, 403);
  assert.equal((await send(restore, 'POST', body, first, proof)).status, 200);
  assert.equal((await send(restore, 'POST', body, first, proof)).status, 403);
  assert.equal((await send(restore, 'POST', { revision: 'changed' }, first, await getProof())).status, 403);
  assert.equal((await send(restore + '?different=1', 'POST', body, first, await getProof())).status, 403);
  assert.equal((await send('/api/backup-server/restore/rev1', 'POST', body, first, await getProof())).status, 403);
  assert.equal((await send('/api/v1/backup/download/rev1', 'GET', undefined, first, await getProof())).status, 403);
  const expired = await getProof();
  advance(APPROVAL_MS);
  assert.equal((await send(restore, 'POST', body, first, expired)).status, 403);
  assert.equal(writes(), 1);
});

test('challenge expires, stops after three failures, and accepts only one concurrent confirmation', async t => {
  const { send, approve, advance } = await appFixture(t);
  const challenge = async () => (await send(path, 'POST', spec)).data.challenge;
  const one = await challenge();
  for (const status of [403, 403, 429]) assert.equal((await approve(one, first, 'invalid-fixture')).status, status);
  assert.equal((await approve(one)).status, 409);
  const two = await challenge();
  advance(CHALLENGE_MS);
  assert.equal((await approve(two)).status, 409);
  const three = await challenge();
  const pair = await Promise.all([approve(three), approve(three)]);
  assert.deepEqual(pair.map(r => r.status).sort(), [200, 409]);
});

test('passkey confirmation is distinct from a master or password prompt', async t => {
  const { send, approve } = await appFixture(t);
  const token = 'passkey-fixture';
  const item = await send('/api/v1/backup/download/test', 'GET', undefined, token);
  assert.equal(item.data.mode, 'passkey');
  assert.equal(item.data.options.userVerification, 'required');
  assert.equal(item.data.options.allowCredentials[0].id, 'fixture-id');
  assert.equal((await approve(item.data.challenge, token)).status, 403);
  const ok = await send(confirm, 'POST', { challenge: item.data.challenge, response: item.data.challenge }, token);
  assert.equal(ok.status, 200);
});

test('immutable login and custom permissions are enforced in SQLite, lookup, role checks and HTTP', async t => {
  const { db, accounts, send, approve, writes } = await appFixture(t);
  const limited = { ...spec, permissions: ['reports.read', 'backups.read'] };
  const prompt = await send(path, 'POST', limited);
  assert.equal(prompt.data.detail, spec.username + ' · Vận hành · 2 quyền tùy chọn');
  assert.equal((await send(path, 'POST', limited, 'passkey-fixture')).status, 403);
  assert.equal((await accounts.list()).accounts.length, 0);
  const create = await send(path, 'POST', limited, first, (await approve(prompt.data.challenge)).data.approval);
  assert.equal(create.status, 201);
  const { id, code } = create.data;
  const password = randomUUID();
  const login = await accounts.login({ username: spec.username, password: code, newPassword: password });
  assert.equal(login.changeRequired, false);
  const token = login.token;
  assert.deepEqual((await accounts.lookup(token))?.permissions, limited.permissions);
  const version = (await accounts.list()).accounts[0].version;
  await assert.rejects(accounts.update(id, { username: 'changed', operation: 'edit', version }), failed(400));
  await assert.rejects(accounts.update(id, { operation: 'lock', version, expectedUsername: 'other.user' }), failed(409));
  await assert.rejects(new Promise<void>((resolve, reject) =>
    db.run('UPDATE admin_accounts SET username=? WHERE id=?', ['changed', id], e => e ? reject(e) : resolve())), /Immutable/);
  assert.equal((await accounts.list()).accounts[0].username, spec.username);
  await assert.rejects(accounts.update(id, { ...spec, username: undefined, operation: 'edit', version }), failed(400));
  await assert.rejects(accounts.update(id, { displayName: spec.displayName, role: 'monitor', permissions: ['reports.read'], operation: 'edit', version }), failed(400));
  await assert.rejects(accounts.create({ ...spec, username: 'extra.test', permissions: ['backups.create'] }), failed(400));
  assert.equal(permitsTeamRequest('operations', 'GET', '/api/v1/system/server-logs', limited.permissions as any), false);
  assert.equal(permitsTeamRequest('operations', 'POST', '/api/v1/backup/trigger', limited.permissions as any), false);
  assert.equal((await send(path, 'GET', undefined, token)).status, 403);
  assert.equal((await send(path + '/reports', 'GET', undefined, token)).status, 200);
  const change = path + '/reports/abc';
  const data = { status: 'resolved', expected: 'open' };
  assert.equal((await send(change, 'PATCH', data, token)).status, 403);
  const edited = await accounts.update(id, { operation: 'edit', version, expectedUsername: spec.username, role: 'operations',
    displayName: spec.displayName, permissions: ['reports.read', 'reports.update'] });
  assert.match(edited.auditTarget, /\+1 −1 quyền/);
  assert.equal((await send(path + '/me', 'GET', undefined, token)).status, 401);
  const again = await accounts.login({ username: spec.username, password });
  assert.equal(again.changeRequired, false);
  const step = await send(change, 'PATCH', data, again.token);
  assert.equal(step.data.mode, 'account');
  assert.equal((await approve(step.data.challenge, again.token, secret)).status, 403);
  const approved = await approve(step.data.challenge, again.token, password);
  assert.equal(approved.status, 200);
  assert.equal((await send(change, 'PATCH', data, again.token, approved.data.approval)).status, 200);
  assert.equal(writes(), 1);
  const journal = await readActivity(db, { group: 'access', days: 1, limit: 50 });
  for (const value of [password, code, token, secret, step.data.challenge, approved.data.approval]) {
    assert.equal(JSON.stringify(journal).includes(value), false);
  }
});

test('only the owner can appoint or demote, and elevation replaces the password and all sessions', async t => {
  const { accounts, send, approve, db, audit } = await appFixture(t);
  const starter = await accounts.create({ ...spec, role: 'support' });
  const old = randomUUID();
  const logged = await accounts.login({ username: starter.username, password: starter.code, newPassword: old });
  assert.equal(logged.changeRequired, false);
  assert.equal((await send(path, 'GET', undefined, logged.token)).status, 403);
  const url = path + '/' + starter.id;
  const edit = async (grant: boolean) => {
    const row = (await accounts.list()).accounts.find(a => a.id === starter.id)!;
    const command = { version: row.version, expectedUsername: row.username, operation: 'edit', role: row.role,
      displayName: row.displayName, permissions: row.permissions, canManageAdmins: grant };
    const prompt = await send(url, 'PATCH', command);
    assert.equal(prompt.status, 428);
    assert.ok(prompt.data.detail.includes(grant ? 'Admin cấp cao' : 'Admin thường'));
    const approval = await approve(prompt.data.challenge);
    return send(url, 'PATCH', command, first, approval.data.approval);
  };
  const appointed = await edit(true);
  assert.equal(appointed.status, 200);
  assert.equal(appointed.data.code.length, 24);
  assert.notEqual(appointed.data.code, starter.code);
  assert.equal(await accounts.lookup(logged.token), null);
  await assert.rejects(accounts.login({ username: starter.username, password: old }), failed(401));
  const next = randomUUID();
  const login = await accounts.login({ username: starter.username, password: appointed.data.code, newPassword: next });
  assert.equal(login.changeRequired, false);
  const manager = await accounts.lookup(login.token);
  assert.ok(manager?.canManageAdmins);
  assert.equal((await send(path + '/me', 'GET', undefined, login.token)).data.account.canManageAdmins, true);
  assert.equal((await send(path, 'GET', undefined, login.token)).data.canAppoint, false);
  assert.equal((await send(path, 'POST', { ...spec, canManageAdmins: true }, login.token)).status, 403);
  const normal = { ...spec, username: 'ngoc.anh', role: 'monitor' };
  const prompt = await send(path, 'POST', normal, login.token);
  assert.equal(prompt.data.mode, 'account');
  const approval = await approve(prompt.data.challenge, login.token, next);
  const created = await send(path, 'POST', normal, login.token, approval.data.approval);
  assert.equal(created.status, 201);
  const before = (await accounts.list()).accounts.find(row => row.id === created.data.id)!;
  const action = { operation: 'lock', version: before.version, expectedUsername: normal.username };
  const lockPath = path + '/' + before.id;
  const lock = await send(lockPath, 'PATCH', action, login.token);
  const pending = await approve(lock.data.challenge, login.token, next);
  assert.equal(pending.status, 200);
  const demoted = await edit(false);
  assert.equal(demoted.status, 200);
  assert.equal(demoted.data.code, undefined);
  assert.equal((await send(lockPath, 'PATCH', action, login.token, pending.data.approval)).status, 401);
  // Even an operation which retained a snapshot of the former manager must recheck authority at write time.
  await assert.rejects(accounts.update(before.id, action, manager), failed(409));
  await assert.rejects(accounts.create({ ...normal, username: 'sau.thu.hoi' }, manager), failed(409));
  assert.equal((await accounts.list()).accounts.find(row => row.id === before.id)?.enabled, true);
  const after = await accounts.login({ username: starter.username, password: next });
  assert.equal(after.changeRequired, false);
  assert.equal((await send(path, 'GET', undefined, after.token)).status, 403);
  await audit.flush();
  const page = await readActivity(db, { days: 1, limit: 100, group: 'team' });
  for (const label of ['Bổ nhiệm admin cấp cao', 'Thu hồi quyền admin cấp cao']) {
    assert.ok(page.items.some(i => i.label === label && i.attention && i.target.includes(starter.username)));
  }
  assert.ok(page.items.some(i => i.method === 'account' && i.name.includes(starter.username) && i.target.includes(normal.username)));
  for (const code of [old, next, appointed.data.code, created.data.code, login.token]) assert.ok(!JSON.stringify(page).includes(code));
});

test('senior admins can only manage ordinary users within their assigned role and individual grants', async t => {
  const { accounts } = await appFixture(t);
  const senior = { ...spec, canManageAdmins: true, role: 'support', permissions: ['reports.read'] };
  const created = await accounts.create(senior);
  const login = await accounts.login({ username: spec.username, password: created.code, newPassword: randomUUID() });
  assert.equal(login.changeRequired, false);
  const manager = await accounts.lookup(login.token);
  assert.ok(manager?.canManageAdmins);
  const peer = await accounts.create({ ...senior, username: 'tuan.ngo' });
  const elevated = await accounts.create({ ...spec, username: 'mai.ngo', permissions: [] });
  const additional = await accounts.create({ ...spec, username: 'an.le', role: 'support' });
  const basic = { ...spec, username: 'binh.ngo', role: 'support', permissions: ['reports.read'] };
  const ordinary = await accounts.create(basic, manager);
  const peers = [peer, created, elevated, additional];
  for (const { id } of peers) {
    for (const operation of ['edit', 'lock', 'reset', 'revokeAll', 'revokeSession']) {
      await assert.rejects(accounts.update(id, { version: 1, operation }, manager), failed(403));
    }
  }
  const list = await accounts.list(manager);
  assert.equal(list.canAppoint, false);
  assert.deepEqual(list.accounts.map(a => a.id), [ordinary.id]);
  for (const extra of [{ canManageAdmins: true }, { role: 'operations' }, { permissions: ['logs'] }]) {
    await assert.rejects(accounts.create({ ...basic, username: 'nhan.vien', ...extra }, manager), failed(403));
    await assert.rejects(accounts.update(ordinary.id, {
      operation: 'edit', version: 1, displayName: basic.displayName, role: basic.role, permissions: basic.permissions, ...extra,
    }, manager), failed(403));
  }
  await assert.rejects(accounts.create({ ...basic, username: 'nhan.vien', canManageAdmins: 'true' }), failed(400));
  await accounts.update(ordinary.id, { operation: 'lock', version: 1 }, manager);
  await accounts.update(ordinary.id, { operation: 'unlock', version: 2 }, manager);
  const reset = await accounts.update(ordinary.id, { operation: 'reset', version: 3 }, manager);
  assert.ok('code' in reset && reset.code);
  const target = await accounts.login({ username: basic.username, password: reset.code, newPassword: randomUUID() });
  assert.equal(target.changeRequired, false);
  const active = (await accounts.list(manager)).accounts[0];
  await accounts.update(ordinary.id, { operation: 'revokeSession', version: active.version, sessionId: active.sessions[0].id }, manager);
  assert.equal(await accounts.lookup(target.token), null);
  assert.equal((await accounts.list()).accounts.length, 5);
});

test('upgrading a legacy SQLite directory keeps names and roles without silently appointing senior admins', async t => {
  const db = memory(t);
  await new Promise<void>((resolve, reject) => db.exec(`
    CREATE TABLE admin_accounts (
      id TEXT PRIMARY KEY, username TEXT UNIQUE, displayName TEXT, role TEXT, enabled INTEGER,
      salt TEXT, passwordHash TEXT, activationUntil INTEGER, createdAt INTEGER, updatedAt INTEGER,
      lastLoginAt INTEGER, version INTEGER
    );
    INSERT INTO admin_accounts VALUES ('stored', 'ha.ngo', 'Hà Ngô', 'monitor', 1, '', '', NULL, 1, 1, NULL, 3);
  `, err => err ? reject(err) : resolve()));
  for (let n = 0; n < 2; n++) {
    const directory = await createAdminAccounts(() => db).list();
    assert.equal(directory.accounts[0].username, 'ha.ngo');
    assert.equal(directory.accounts[0].canManageAdmins, false);
    assert.equal(directory.accounts[0].version, 3);
    assert.deepEqual(directory.accounts[0].permissions, ['logs']);
  }
});

test('Git and process history distinguish push, commit and run without storing raw source lines', async t => {
  const db = memory(t);
  const now = Date.now(), stamp = Math.floor(now / 1000) - 10, revision = 'abc934fe' + 'a'.repeat(32);
  const line = revision + '\trefs/remotes/origin/main@{' + stamp + '}\tBình Lê\t';
  const events = gitEvents(line + 'update by push\n' + line + 'fetch https://example.invalid\n' +
    line.replace('origin/main', 'origin/other') + 'update by push', 'push', now);
  assert.equal(events.length, 1);
  assert.equal(events[0].action, 'deployment.push');
  assert.equal(events[0].actor?.target, 'main · abc934fe');
  const commit = gitEvents(revision + '\t' + (stamp - 1) + '\tAn Nguyễn', 'commit', now);
  assert.equal(commit[0].action, 'deployment.commit');
  assert.equal(gitEvents(revision + '\t' + (stamp + 180) + '\tAn', 'commit', now).length, 0);
  const run = [
    { event: 'starting', id: revision.slice(0, 12), run: 'run-Abc123', extra: 'unsafe-custom-value' },
    { event: 'http.ready', extra: 'private-string' }, { event: 'exit', code: 1 },
  ].map((record, i) => JSON.stringify({ time: new Date(now - 5000 + i).toISOString(), ...record })).join('\n');
  const history = supervisorEvents(run, now);
  assert.deepEqual(history.map(e => e.action), ['deployment.start', 'deployment.exit']);
  const { appendActivity } = await import('../server/core/adminActivity');
  for (const e of [...events, ...commit, ...history]) {
    await appendActivity(db, e); await appendActivity(db, e);
  }
  const page = await readActivity(db, { days: 1, limit: 25, group: 'deployment' });
  assert.equal(page.counts.total, 4);
  assert.equal(page.counts.error, 1);
  assert.ok(page.items.some(i => i.method === 'git' && i.name === 'Bình Lê'));
  assert.doesNotMatch(JSON.stringify(page), /unsafe-custom-value|private-string|importKey|update by push|example.invalid/);
  assert.equal((await readActivity(db, { days: 1, limit: 25, group: 'login' })).counts.total, 0);
  const journal = createDeploymentJournal(() => db, { release: revision.slice(0, 12), runId: 'run-Def456' });
  await journal.start(); await journal.start(); await journal.stop(); await journal.stop();
  assert.equal((await readActivity(db, { days: 1, limit: 25, group: 'deployment' })).counts.total, 6);
});

test('activity login filter combines all sign-in methods but excludes unrelated administrative actions', async t => {
  const db = memory(t);
  const { appendActivity } = await import('../server/core/adminActivity');
  for (const action of ['access.login', 'team.activate', 'team.login', 'access.passkey', 'access.appLogin',
    'access.untrustedLogin', 'project.login', 'access.logout', 'access.confirm', 'team.lock'] as const) {
    await appendActivity(db, { action, recordedAt: Date.now(), durationMs: 1, status: action === 'access.login' ? 401 : 200 });
  }
  const result = await readActivity(db, { days: 1, limit: 25, group: 'login' });
  assert.deepEqual(result.counts, { total: 7, accepted: 6, denied: 1, error: 0 });
});
