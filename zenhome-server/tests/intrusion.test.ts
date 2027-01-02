import test, { type TestContext } from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { randomUUID } from 'node:crypto';
import express, { type RequestHandler } from 'express';
import sqlite3 from 'sqlite3';
import { appendActivity, readActivity } from '../server/core/adminActivity';
import { createIntrusionDefense, defensePolicy } from '../server/core/intrusionDefense';
import { createStepUp } from '../server/core/stepUp';
import type { ActivityEvent } from '../server/core/adminActivity';

const access = '/api/v1/admin-accounts/login';
const decoy = '/api/v1/internal/zenhome-export.zip';
const remove = '/api/v1/system/intrusion/release';
const confirm = '/api/v1/auth/confirm';
const user = randomUUID(), peer = randomUUID(), owner = randomUUID(), proof = randomUUID();

async function fixture(t: TestContext, remote = false) {
  const events: ActivityEvent[] = [];
  const record = async (item: ActivityEvent) => { events.push(item); };
  let time = Date.now();
  let logins = 0, changes = 0;
  const guard = createIntrusionDefense({ record, now: () => time });
  const gate = createStepUp({ now: () => time, record, rpId: () => 'example.test', verify: async req => req.body.password === proof });
  const app = express();
  app.set('trust proxy', remote ? 1 : false);
  app.use(guard.traps);
  app.use(express.json({ limit: '4kb' }));
  app.use('/api', guard.observe);
  app.post(access, (req, res) => {
    logins++;
    res.sendStatus(req.body.valid ? 200 : 401);
  });
  app.get('/render-heartbeat', (_req, res) => res.sendStatus(200));
  app.post('/api/v1/mobile-action', (_req, res) => res.sendStatus(200));
  const signed: RequestHandler = (req, res, next) => {
    const token = req.get('Authorization');
    if (!token || ![user, peer, owner].includes(token)) { res.sendStatus(401); return; }
    req.authToken = token;
    req.user = { uid: token === owner ? 'admin' : 'staff', role: 'admin', displayName: 'An Lê',
      authenticatedAt: time, authMethod: token === owner ? 'shared' : 'account' };
    if (!guard.stopSession(req, res)) next();
  };
  app.post('/api/deny', signed, (_req, res) => res.sendStatus(403));
  app.post('/api/granted', signed, (_req, res) => { changes++; res.sendStatus(200); });
  app.post('/api/v1/auth/logout', signed, (_req, res) => res.sendStatus(200));
  app.get('/api/v1/admin-accounts/me', signed, (_req, res) => res.sendStatus(200));
  app.get('/api/state', signed, (req, res) => { res.json(guard.snapshot(req.user)); });
  app.post(confirm, signed, gate.guard, gate.confirm);
  app.post(remove, signed, gate.guard, guard.release);
  const server = app.listen(0, '127.0.0.1');
  t.after(() => { server.closeAllConnections(); server.close(); });
  await once(server, 'listening');
  const addr = server.address();
  assert.ok(addr && typeof addr !== 'string');
  async function request(path: string, options: {
    method?: string; token?: string; data?: object | string; approval?: string; forwarded?: string;
  } = {}) {
    const { token, data, method = data === undefined ? 'GET' : 'POST', approval, forwarded } = options;
    const res = await fetch('http://127.0.0.1:' + addr.port + path, {
      method, redirect: 'error', signal: AbortSignal.timeout(5000), headers: {
        Connection: 'close', 'User-Agent': 'Windows Edg/123.0 private-agent-string',
        ...(token && { Authorization: token }), ...(approval && { 'X-ZenHome-Approval': approval }),
        ...(forwarded && { 'X-Forwarded-For': forwarded }), ...(data !== undefined && { 'Content-Type': 'application/json' }),
      },
      body: typeof data === 'string' ? data : JSON.stringify(data),
    });
    const text = await res.text();
    return { status: res.status, retry: res.headers.get('Retry-After'), cache: res.headers.get('Cache-Control'),
      text, data: res.headers.get('Content-Type')?.includes('application/json') ? JSON.parse(text) : undefined };
  }
  const status = () => guard.snapshot(undefined);
  return { request, events, status, guard, count: () => ({ logins, changes }), advance: (ms: number) => { time += ms; } };
}

test('inert decoys short-circuit body parsing and do not retain private fields or reveal anything', async t => {
  const { request, events, status } = await fixture(t);
  const secret = randomUUID();
  const first = await request(decoy + '?name=' + secret, { data: '{not-json', token: user, forwarded: '192.0.2.41' });
  assert.equal(first.status, 404);
  assert.equal(first.text, '');
  assert.match(first.cache!, /no-store/);
  assert.equal(status().traps, 1);
  assert.equal(status().active, 0);
  assert.equal(events[0].action, 'security.decoy');
  assert.equal(events[0].actor?.role, 'unknown');
  assert.match(events[0].actor?.target ?? '', /^Nguồn [A-P]{12}$/);
  await request(decoy, { method: 'OPTIONS' });
  assert.equal(status().traps, 1);
  assert.equal((await request(access, { data: { valid: true } })).status, 200);
  const db = new sqlite3.Database(':memory:');
  try {
    await appendActivity(db, events[0]);
    const page = await readActivity(db, { group: 'security', limit: 25, days: 1 });
    assert.deepEqual(page.counts, { total: 1, denied: 1, accepted: 0, error: 0 });
    assert.equal(page.items[0].attention, true);
    assert.equal(page.items[0].target, events[0].actor?.target);
  } finally { db.close(); }
  const data = JSON.stringify([events, status()]);
  for (const value of [secret, user, decoy, 'private-agent-string', '127.0.0.1', '192.0.2.41', '{not-json']) {
    assert.equal(data.includes(value), false);
  }
});

test('risk decays, repeated signals combine, and local sign-in holds never affect the app, existing sessions or IoT', async t => {
  const { request, events, status, advance, count } = await fixture(t);
  await request(decoy);
  advance(defensePolicy.windowMs);
  await request(access, { data: { username: 'root' } });
  assert.ok(events.some(e => e.action === 'security.reserved'));
  for (let n = 0; n < 2; n++) await request(access, { data: { username: 'fixture' } });
  assert.equal(status().active, 0);
  await request(access, { data: { username: 'fixture' } });
  assert.equal(status().active, 1);
  assert.equal(count().logins, 4);
  assert.equal(events.filter(e => e.action === 'security.holdLogin').length, 1);
  const denied = await request(access, { data: { valid: true }, forwarded: '192.0.2.77' });
  assert.equal(denied.status, 429);
  assert.equal(denied.retry, '30');
  assert.equal(denied.data.code, 'TEMPORARILY_LIMITED');
  assert.equal(count().logins, 4);
  assert.equal((await request('/api/granted', { data: {}, token: peer })).status, 200);
  assert.equal((await request('/api/v1/mobile-action', { data: {} })).status, 200);
  assert.equal((await request('/render-heartbeat')).status, 200);
  assert.equal(status().stopped, 1);
  advance(defensePolicy.localMs);
  assert.equal(status().active, 0);
  assert.equal((await request(access, { data: { valid: true } })).status, 200);
});

test('trusted proxy deployments isolate distinct sources and do not extend the hold on retries', async t => {
  const { request, advance, events, status } = await fixture(t, true);
  const first = '192.0.2.1', second = '192.0.2.2';
  for (let i = 0; i < 3; i++) await request(decoy, { forwarded: first });
  assert.equal(status().active, 1);
  assert.equal(events.filter(e => e.action === 'security.decoy').length, 1);
  assert.equal((await request(access, { data: { valid: true }, forwarded: second })).status, 200);
  const blocked = () => request(access, { data: { valid: true }, forwarded: first });
  assert.equal((await blocked()).retry, '300');
  advance(defensePolicy.remoteMs - 1);
  assert.equal((await blocked()).retry, '1');
  advance(1);
  assert.equal((await blocked()).status, 200);
  assert.equal(status().stopped, 2);
  assert.ok(!JSON.stringify([events, status()]).includes(first));
});

test('session restrictions bind to one authenticated session, preserve logout, and require owner approval to lift', async t => {
  const { request, events, status, guard, count } = await fixture(t);
  for (let i = 0; i < 5; i++) await request('/api/deny', { data: {}, token: user });
  const held = status().holds[0];
  assert.equal(held.scope, 'session');
  assert.equal(guard.activeCount(), 1);
  assert.equal(guard.restricted(user), true);
  assert.equal(guard.restricted(peer), false);
  assert.equal((await request('/api/granted', { data: {}, token: user })).status, 429);
  assert.equal((await request('/api/granted', { data: {}, token: peer })).status, 200);
  assert.equal(count().changes, 1);
  assert.equal((await request('/api/v1/admin-accounts/me', { token: user })).status, 200);
  assert.equal((await request('/api/v1/auth/logout', { data: {}, token: user })).status, 200);
  assert.equal((await request('/api/state', { token: peer })).data.canRelease, false);
  assert.equal((await request('/api/state', { token: owner })).data.canRelease, true);
  const lift = { ref: held.ref, until: held.until };
  assert.equal((await request(remove, { data: lift })).status, 401);
  assert.equal((await request(remove, { data: lift, token: peer })).status, 403);
  const authorized = async (data: typeof lift) => {
    const challenge = await request(remove, { data, token: owner });
    assert.equal(challenge.status, 428);
    assert.ok(challenge.data.detail.includes(held.ref));
    const verified = await request(confirm, { data: { challenge: challenge.data.challenge, password: proof }, token: owner });
    return verified.data.approval;
  };
  const stale = { ...lift, until: held.until + 1 };
  assert.equal((await request(remove, { data: stale, token: owner, approval: await authorized(stale) })).status, 409);
  assert.equal(status().active, 1);
  assert.equal((await request(remove, { data: lift, token: owner, approval: await authorized(lift) })).status, 200);
  assert.equal(guard.activeCount(), 0);
  assert.equal(guard.restricted(user), false);
  assert.equal(status().active, 0);
  assert.equal(status().released, 1);
  assert.equal((await request('/api/granted', { data: {}, token: user })).status, 200);
  assert.equal(events.filter(e => e.action === 'security.holdSession').length, 1);
  assert.ok(events.some(e => e.actor?.name === 'An Lê'));
  for (const credential of [owner, proof, user, peer]) assert.ok(!JSON.stringify([status(), events]).includes(credential));
});

test('expired sessions and ordinary prompts do not cause holds, invalid confirmations do', async t => {
  const { request, status, events } = await fixture(t);
  for (let n = 0; n < 7; n++) {
    assert.equal((await request('/api/granted', { data: {} })).status, 401);
    assert.equal((await request(remove, { data: {}, token: owner })).status, 428);
  }
  assert.equal(status().restrictions, 0);
  for (let n = 0; n < 4; n++) {
    const prompt = await request(remove, { data: {}, token: owner });
    assert.equal((await request(confirm, { token: owner, data: { challenge: prompt.data.challenge, password: 'fixture' } })).status, 403);
  }
  assert.equal(status().active, 1);
  assert.ok(events.some(e => e.action === 'security.proof'));
  assert.equal(status().holds[0].scope, 'session');
});
