import test from 'node:test';
import assert from 'node:assert/strict';
import { previewBackup, restoreBackup, RestoreError } from '../src/services/backupRestore';

const preview = {
  revision: '2'.repeat(64), createdAt: '2027-01-01T02:03:04.000Z', sizeBytes: 500,
  totalDocuments: 7, missingUid: 1, counts: { profiles: 2, related: 3, schedules: 1, timers: 1 },
};
const signal = new AbortController().signal;

test('only explicit restore posts the exact reviewed revision and reports skipped records', async t => {
  const requests: string[] = [];
  t.mock.method(globalThis, 'fetch', async (url: string, init: RequestInit) => {
    requests.push(url);
    assert.equal(new Headers(init.headers).get('authorization'), 'Bearer fixture');
    assert.equal(init.redirect, 'error');
    assert.equal(init.cache, 'no-store');
    if (init.method === 'POST') {
      assert.deepEqual(JSON.parse(init.body as string), { revision: preview.revision });
      return Response.json({ success: true, restoredDocuments: 4, skippedDocuments: 3 });
    }
    assert.equal(init.signal, signal);
    return Response.json({ success: true, preview });
  });
  const reviewed = await previewBackup('id 123', 'fixture', signal);
  assert.deepEqual(requests, ['/api/v1/backup/preview/id%20123']);
  assert.deepEqual(await restoreBackup('id 123', 'fixture', reviewed), { restored: 4, skipped: 3 });
  assert.equal(requests[1], '/api/v1/backup/restore/id%20123');
  assert.equal(requests.length, 2);
});

test('missing revisions, incomplete counts and invalid dates cannot enable restore', async t => {
  let data: unknown;
  const fetch = t.mock.method(globalThis, 'fetch', async () => Response.json({ success: true, preview: data }));
  for (data of [null, {}, { ...preview, revision: '' }, { ...preview, totalDocuments: 6 },
    { ...preview, createdAt: 'not-a-date' }, { ...preview, missingUid: 4 }, { ...preview, counts: {} }]) {
    await assert.rejects(previewBackup('sample', 'fixture', signal), RestoreError);
  }
  await assert.rejects(restoreBackup('sample', 'fixture', { ...preview, totalDocuments: 0 }), RestoreError);
  assert.equal(fetch.mock.callCount(), 7);
});

test('a stale file, denied operation, ambiguous result or unavailable server never triggers an automatic retry', async t => {
  let status = 409;
  const fetch = t.mock.method(globalThis, 'fetch', async () =>
    Response.json({ success: true, restoredDocuments: 3, skippedDocuments: 3, error: 'internal-fixture' }, { status }));
  for (status of [409, 422, 423, 401, 403, 500, 200]) {
    await assert.rejects(restoreBackup('sample', 'fixture', preview), (error: unknown) =>
      error instanceof RestoreError && !error.message.includes('internal-fixture')
        && (status === 200 ? error.message.includes('Chưa xác nhận') : error.status === status));
  }
  assert.equal(fetch.mock.callCount(), 7);
});
