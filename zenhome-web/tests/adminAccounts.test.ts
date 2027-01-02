import assert from 'node:assert/strict';
import test from 'node:test';
import { ActivityReadError } from '../src/services/adminActivity';
import { checkDirectory, loginAccount, modifyAccount, readAccounts, type AdminAccount } from '../src/services/adminAccounts';
import { getPathForTab, getTabFromPath } from '../src/utils/routes';

const user: AdminAccount = {
  username: 'ha.tran', displayName: 'Hà Trần', role: 'support', enabled: true, id: 'public-account',
  version: 8, createdAt: 100, updatedAt: 101, lastLoginAt: 102, activationUntil: null,
  sessions: [{ id: 'session-reference', machine: 'Windows · Edge', createdAt: 102, expiresAt: 1000 }],
};

test('admin directory deep links and known account fields survive a reload', () => {
  assert.equal(getTabFromPath('/admin/admins/'), 'admins');
  assert.equal(getPathForTab('admins'), '/admin/admins');
  const page = { asOf: 120, accounts: [user] };
  assert.equal(checkDirectory(page), page);
  for (const invalid of [{ role: 'owner' }, { version: 0 }, { enabled: 'false' }, { sessions: [{}] },
    { sessions: [{ ...user.sessions[0], expiresAt: 100 }] }, { activationUntil: -1 }]) {
    assert.throws(() => checkDirectory({ ...page, accounts: [{ ...user, ...invalid }] } as any), ActivityReadError);
  }
});

test('browser sends activation credentials in a non-cached POST only and forwards the exact account version', async t => {
  const original = globalThis.fetch;
  t.after(() => { globalThis.fetch = original; });
  const sent: { url: string; init?: RequestInit }[] = [];
  globalThis.fetch = async (url, init) => {
    sent.push({ url: String(url), init });
    return Response.json({ success: true, changeRequired: true });
  };
  const result = await loginAccount(user.username, 'test-activation-only', undefined, 'Máy phòng trực');
  assert.equal(result.changeRequired, true);
  assert.equal(sent[0].url, '/api/v1/admin-accounts/login');
  assert.equal(sent[0].init?.method, 'POST');
  assert.equal(sent[0].init?.cache, 'no-store');
  assert.equal(sent[0].init?.redirect, 'error');
  assert.ok(!new Headers(sent[0].init?.headers).has('Authorization'));
  assert.deepEqual(JSON.parse(String(sent[0].init?.body)), { username: user.username, password: 'test-activation-only', machineName: 'Máy phòng trực' });
  await modifyAccount('session-fixture', user, 'revokeSession', { sessionId: user.sessions[0].id });
  assert.equal(sent[1].url, '/api/v1/admin-accounts/public-account');
  assert.equal(sent[1].init?.method, 'PATCH');
  assert.equal(new Headers(sent[1].init?.headers).get('Authorization'), 'Bearer session-fixture');
  assert.deepEqual(JSON.parse(String(sent[1].init?.body)), { version: 8, operation: 'revokeSession', sessionId: 'session-reference', expectedUsername: user.username });
});

test('expired sessions and denied requests are distinguishable from network errors', async t => {
  const original = globalThis.fetch;
  t.after(() => { globalThis.fetch = original; });
  for (const status of [401, 403, 429, 503]) {
    globalThis.fetch = async () => new Response('untrusted server body', { status });
    await assert.rejects(readAccounts('fixture', new AbortController().signal), (error: unknown) =>
      error instanceof ActivityReadError && error.status === status && !error.message.includes('untrusted'));
  }
});
