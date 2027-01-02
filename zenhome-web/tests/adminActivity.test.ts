import test from 'node:test';
import assert from 'node:assert/strict';
import { getPathForTab, getTabFromPath } from '../src/utils/routes';
import { ActivityReadError, parseActivityPage, readAdminActivity } from '../src/services/adminActivity';

const item = { id: 41, label: 'Khôi phục dữ liệu', status: 503, outcome: 'error', recordedAt: 1000, durationMs: 50 };
const page = {
  success: true, asOf: 1200, counts: { total: 7, accepted: 4, denied: 1, error: 2 },
  items: [item], nextBefore: 41, missed: 0,
};
const filter = { days: 7, group: 'backup', outcome: 'error', before: 45 } as const;

test('direct, hash and normalized links all open the activity view', () => {
  assert.equal(getPathForTab('activity'), '/admin/activity');
  assert.equal(getTabFromPath('/admin/activity/'), 'activity');
  assert.equal(getTabFromPath('/', '#/admin/activity'), 'activity');
});

test('the web client uses only the authenticated same-origin API and projects event fields', async t => {
  const controller = new AbortController();
  const token = 'local-test-session';
  t.mock.method(globalThis, 'fetch', async (url: string, init: RequestInit) => {
    assert.equal(url, '/api/v1/system/admin-activity?days=7&limit=25&group=backup&outcome=error&before=45');
    assert.equal(new Headers(init.headers).get('authorization'), 'Bearer ' + token);
    assert.equal(init.cache, 'no-store');
    assert.equal(init.redirect, 'error');
    assert.equal(init.signal, controller.signal);
    return Response.json({ ...page, items: [{ ...item, payload: 'not shown' }] });
  });
  const result = await readAdminActivity(token, filter, controller.signal);
  assert.deepEqual(result.items, [item]);
  assert.equal(result.nextBefore, 41);
});

test('invalid totals, malformed pages and non-progressing cursors are never displayed as an empty history', () => {
  for (const invalid of [
    null, {}, { ...page, success: false }, { ...page, asOf: 'today' }, { ...page, missed: -1 },
    { ...page, counts: { ...page.counts, error: 99 } }, { ...page, items: [null] },
    { ...page, items: [item, item] }, { ...page, nextBefore: 47 }, { ...page, items: [] },
    { ...page, items: [{ ...item, id: 45 }] }, { ...page, items: [{ ...item, label: '' }] },
    { ...page, items: [{ ...item, recordedAt: Number.MAX_SAFE_INTEGER }] },
    { ...page, items: [{ ...item, status: '503' }] }, { ...page, items: [{ ...item, durationMs: -1 }] },
    { ...page, items: [{ ...item, outcome: 'accepted' }] },
  ]) assert.throws(() => parseActivityPage(invalid, filter), ActivityReadError);
  assert.equal(parseActivityPage({ ...page, items: [], nextBefore: null }, filter).items.length, 0);
  assert.equal(parseActivityPage({ ...page, items: [{ ...item, status: null }] }, filter).items[0].status, null);
});

test('failed reads preserve status for session handling and never display internal messages', async t => {
  let status = 401;
  t.mock.method(globalThis, 'fetch', async () => new Response('private-fixture-message', { status }));
  for (status of [401, 403, 404, 429, 503, 500]) {
    await assert.rejects(readAdminActivity('sample', filter, new AbortController().signal), (error: unknown) =>
      error instanceof ActivityReadError && error.status === status && !error.message.includes('private-fixture-message'));
  }
  status = 200;
  await assert.rejects(readAdminActivity('sample', filter, new AbortController().signal), ActivityReadError);
});
