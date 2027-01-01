import test from 'node:test';
import assert from 'node:assert/strict';
import { DashboardReadError, describeIssues, detectDataSource, readDashboard } from '../src/services/dashboardRead';

const empty = { success: true, customers: [], crashLogs: [], bugReports: [], databaseDocs: [], stats: {totalDevices: 0} };
const signal = new AbortController().signal;

test('a forced check requests a fresh dashboard and accepts an empty database', async t => {
  const request = t.mock.method(globalThis, 'fetch', async (url: string, init: RequestInit) => {
    assert.equal(url, '/api/v1/system/dashboard-sync?force=true');
    assert.equal(init.cache, 'no-store');
    assert.equal(init.redirect, 'error');
    assert.equal(init.signal, signal);
    return Response.json(empty);
  });
  assert.deepEqual(await readDashboard('test', true, signal), empty);
  assert.equal(request.mock.callCount(), 1);
});

test('broken or incomplete responses do not masquerade as an empty collection', async t => {
  const replies = [new Response('<html>invalid</html>'), Response.json({ success: true }),
    Response.json({ ...empty, customers: [{ id: 'a' }] }),
    Response.json({ ...empty, databaseDocs: [null] }), Response.json({ ...empty, success: false })];
  t.mock.method(globalThis, 'fetch', async () => replies.shift());
  while (replies.length) await assert.rejects(readDashboard('test', false, signal), /định dạng/);
});

test('authentication, authorization, throttling and database errors stay distinct', async t => {
  const cases = [[401, /hết hạn/], [403, /chưa được phép/], [429, /quá nhiều/], [503, /Firestore/]] as const;
  for (const [status, pattern] of cases) {
    const mock = t.mock.method(globalThis, 'fetch', async () => new Response('private details', { status }));
    await assert.rejects(readDashboard('test', false, signal), e => e instanceof DashboardReadError &&
      e.status === status && pattern.test(e.message) && !e.message.includes('private details'));
    mock.mock.restore();
  }
});

test('legacy source detection only labels confirmed local data, and never guesses cloud', async t => {
  const replies = [Response.json({ subsystems: { firestore: { region: 'local' } } }),
    Response.json({ region: 'unknown' }), new Response(null, {status: 500})];
  t.mock.method(globalThis, 'fetch', async () => replies.shift());
  assert.equal(await detectDataSource('test', signal), 'emulator');
  assert.equal(await detectDataSource('test', signal), 'unknown');
  assert.equal(await detectDataSource('test', signal), 'unknown');
});

test('partial reads list only known section labels and suppress raw errors', () => {
  assert.equal(describeIssues([]), '');
  assert.equal(describeIssues(['sessions', 'sessions', 'private details']),
    'Chưa tải đủ dữ liệu về phiên đăng nhập, mục khác.');
});
