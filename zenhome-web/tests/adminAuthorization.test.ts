import test from 'node:test';
import assert from 'node:assert/strict';
import { checkDirectory, delegableRights, delegableRoles, rightsOf, toggleRight, type AdminAccount } from '../src/services/adminAccounts';
import { adminFetch, approvedOrigin, isChallenge } from '../src/services/adminFetch';

const account: AdminAccount = {
  id: 'account-1', username: 'linh.tran', displayName: 'Linh Trần', role: 'operations',
  enabled: true, version: 3, createdAt: 10, updatedAt: 15, activationUntil: null, lastLoginAt: null, sessions: [],
};
test('grant editor stays inside the role and maintains read dependencies in both directions', () => {
  assert.deepEqual(toggleRight('support', ['logs'], 'backups.create', true), ['logs']);
  const backup = toggleRight('operations', [], 'backups.create', true);
  assert.deepEqual(backup, ['backups.read', 'backups.create']);
  assert.deepEqual(toggleRight('operations', backup, 'backups.read', false), []);
  const support = toggleRight('support', ['logs'], 'reports.update', true);
  assert.deepEqual(support, ['logs', 'reports.read', 'reports.update']);
  assert.deepEqual(toggleRight('support', support, 'reports.read', false), ['logs']);
  assert.deepEqual(rightsOf({ ...account, permissions: [] }), []);
  assert.deepEqual(rightsOf({ ...account, role: 'monitor' }), ['logs']);
});

test('senior role editor never offers privileges outside the delegated scope', () => {
  const manager: AdminAccount = { ...account, role: 'support', permissions: ['reports.read'], canManageAdmins: true };
  assert.deepEqual(delegableRoles(manager), ['monitor', 'support']);
  assert.deepEqual(delegableRoles(account), []);
  assert.deepEqual(delegableRights('support', manager), ['reports.read']);
  assert.deepEqual(delegableRights('monitor', manager), []);
  assert.deepEqual(delegableRights('operations', manager), []);
  assert.equal(delegableRights('operations').length, 5);
  assert.throws(() => checkDirectory({ asOf: 30, accounts: [{ ...account, canManageAdmins: true }] }));
  assert.throws(() => checkDirectory({ asOf: 30, accounts: [{ ...account, canManageAdmins: 1 } as any] }));
});

test('directory rejects inconsistent grants and never treats an empty permission list as full access', () => {
  const page = (permissions: unknown) => checkDirectory({ asOf: 30, accounts: [
    { ...account, permissions } as AdminAccount,
  ] });
  for (const p of [null, 'logs', ['owner'], ['logs', 'logs'], ['reports.update'], ['backups.create']]) {
    assert.throws(() => page(p));
  }
  assert.deepEqual(rightsOf(page([]).accounts[0]), []);
  assert.deepEqual(rightsOf(page(['reports.read']).accounts[0]), ['reports.read']);
  assert.throws(() => checkDirectory({ asOf: 30, accounts: [{ ...account, role: 'monitor', permissions: ['reports.read'] }] }));
});

test('only a valid challenge from the local API can prompt for fresh authentication', () => {
  const current = new URL('https://admin.example.test/admin');
  const local = new URL('http://127.0.0.1:5173/admin');
  assert.equal(approvedOrigin(new URL('/api/v1/auth/confirm', current), current), true);
  assert.equal(approvedOrigin(new URL('http://127.0.0.1:5000/api'), local), true);
  for (const url of ['http://admin.example.test/', 'https://remote.example.test/', 'https://user@admin.example.test/', 'https://admin.example.test:5000/']) {
    assert.equal(approvedOrigin(new URL(url), current), false);
  }
  const value = { code: 'REAUTH_REQUIRED', mode: 'account', scope: 'once', title: 'Kiểm tra', expiresAt: Date.now() + 60_000, challenge: 'A'.repeat(43) };
  assert.ok(isChallenge(value));
  assert.ok(isChallenge({ ...value, mode: 'passkey', options: { challenge: value.challenge } }));
  for (const input of [{ mode: 'none' }, { title: '' }, { scope: 'any' }, { challenge: 'bad' },
    { mode: 'passkey' }, { mode: 'passkey', options: { challenge: 'other' } }, { expiresAt: null }]) {
    assert.equal(isChallenge({ ...value, ...input }), false);
  }
});

test('WebAdmin rejects foreign destinations before sending any credentials', async t => {
  const saved = Object.getOwnPropertyDescriptor(globalThis, 'window');
  const original = globalThis.fetch;
  t.after(() => {
    globalThis.fetch = original;
    if (saved) Object.defineProperty(globalThis, 'window', saved);
    else Reflect.deleteProperty(globalThis, 'window');
  });
  Object.defineProperty(globalThis, 'window', { configurable: true, value: { location: new URL('https://admin.example.test/admin') } });
  let sent = 0;
  globalThis.fetch = async () => { sent++; return Response.json({ success: true }); };
  const init = { headers: { Authorization: 'Bearer test-session' } };
  assert.equal((await adminFetch('https://external.example.test/api/v1/test', init)).status, 403);
  assert.equal((await adminFetch('//external.example.test/api/v1/test', init)).status, 403);
  assert.equal(sent, 0);
  assert.equal((await adminFetch('/api/v1/test', init)).status, 200);
  assert.equal(sent, 1);
});

test('admin fetch never repeats a write on uncertain transport or a malformed prompt', async t => {
  const original = globalThis.fetch;
  t.after(() => { globalThis.fetch = original; });
  let sent = 0;
  globalThis.fetch = async (_url, init) => {
    sent++;
    assert.equal(init?.cache, 'no-store');
    assert.equal(init?.redirect, 'error');
    if (sent === 1) throw new TypeError('network');
    return Response.json({ code: 'REAUTH_REQUIRED' }, { status: 428 });
  };
  await assert.rejects(adminFetch('/api/action', { method: 'POST' }), TypeError);
  assert.equal(sent, 1);
  assert.equal((await adminFetch('/api/action', { method: 'POST' })).status, 428);
  assert.equal(sent, 2);
});
