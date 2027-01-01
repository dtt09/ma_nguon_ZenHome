import assert from 'node:assert/strict';
import test from 'node:test';
import { writeDashboard } from '../src/services/dashboardActions';

test('one batch request followed by one refresh, regardless of the number of matching rows', async t => {
  const calls: string[] = [];
  t.mock.method(globalThis, 'fetch', async (url: string, init: RequestInit) => {
    calls.push(init.method + ' ' + url);
    assert.deepEqual(JSON.parse(String(init.body)), { action: 'resolve', filterType: 'socket' });
    return Response.json({ success: true, modifiedCount: 190, message: 'saved' });
  });
  const result = await writeDashboard('mock', async () => { calls.push('refresh'); },
    'batch-resolve-crashes', 'POST', { action: 'resolve', filterType: 'socket' });
  assert.equal(result.message, 'saved');
  assert.deepEqual(calls, ['POST /api/v1/system/batch-resolve-crashes', 'refresh']);
});

test('failed or malformed acknowledgements are never treated as successful writes', async t => {
  const replies = [
    Response.json({ success: false, error: 'not saved' }),
    Response.json({ success: true }, { status: 503 }),
    new Response('not JSON'),
    Response.json({}),
  ];
  t.mock.method(globalThis, 'fetch', async () => replies.shift());
  const refresh = t.mock.fn(async () => {});
  for (let i = 0; i < 4; i++) {
    await assert.rejects(writeDashboard('mock', refresh, 'bug-reports/example', 'DELETE'),
      i === 0 ? /not saved/ : /thất bại/);
  }
  assert.equal(refresh.mock.callCount(), 0);
});

test('a partially committed batch refreshes once and still reports the failure', async t => {
  t.mock.method(globalThis, 'fetch', async () =>
    Response.json({ success: false, modifiedCount: 400, error: 'incomplete' }, { status: 500 }));
  const refresh = t.mock.fn(async () => {});
  await assert.rejects(writeDashboard('mock', refresh, 'batch-resolve-crashes', 'POST'), /incomplete/);
  assert.equal(refresh.mock.callCount(), 1);
});
