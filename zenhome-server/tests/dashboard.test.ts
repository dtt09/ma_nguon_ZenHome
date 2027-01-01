import test from 'node:test';
import assert from 'node:assert/strict';
import type { Firestore } from 'firebase-admin/firestore';
import { createDashboardCache } from '../server/core/dashboardCache';
import { applyCrashBatch, matchesCrash } from '../server/core/crashBatch';

test('an old read finishing last cannot replace a newer dashboard after a write', async () => {
  const complete: Array<(value: string) => void> = [];
  const cache = createDashboardCache(() => new Promise<string>(resolve => complete.push(resolve)), 4000);
  const old = cache.read();
  const joined = cache.read();
  assert.equal(complete.length, 1);
  cache.invalidate();
  const fresh = cache.read(true);
  assert.equal(complete.length, 2);
  complete[1]('updated');
  assert.deepEqual(await fresh, { data: 'updated', cached: false });
  complete[0]('old');
  await Promise.all([old, joined]);
  assert.deepEqual(await cache.read(), { data: 'updated', cached: true });
});

test('a rejected load can be retried and force refreshes a cached result', async () => {
  let count = 0;
  const cache = createDashboardCache(async () => {
    if (++count === 1) throw new Error('offline');
    return count;
  }, 4000);
  await assert.rejects(cache.read(), /offline/);
  assert.equal((await cache.read()).data, 2);
  assert.equal((await cache.read()).cached, true);
  assert.equal((await cache.read(true)).data, 3);
});

test('socket matching uses the title or message, never a generic network error', () => {
  assert.equal(matchesCrash({ errorMessage: 'SocketException' }, 'socket'), true);
  assert.equal(matchesCrash({ errorTitle: 'SOCKET failure' }, 'socket'), true);
  assert.equal(matchesCrash({ errorMessage: 'network down' }, 'socket'), false);
  assert.equal(matchesCrash({ errorTitle: 12, errorMessage: null }, 'socket'), false);
  assert.equal(matchesCrash({ errorTitle: 'MQTT' }, 'mqtt'), true);
  assert.equal(matchesCrash({}, 'all'), true);
});

function fakeStore(size: number, failAt = 0) {
  const doc = (ref: string, data: object) => ({ ref, data: () => data });
  const top = Array.from({ length: size }, (_, i) => doc('global-' + i, { errorMessage: 'Socket' }));
  const nested = [
    doc('user-1', { errorTitle: 'socket error' }),
    doc('user-2', { errorMessage: 'network error' }),
    doc('user-3', { errorMessage: 'socket error', isResolved: true }),
  ];
  const user = { ref: { collection: () => ({ get: async () => ({ docs: nested }) }) } };
  const writes: string[][] = [];
  let attempt = 0;
  const db = {
    collection: (name: string) => name === 'users'
      ? { select: () => ({ get: async () => ({ docs: [user] }) }) }
      : { get: async () => ({ docs: top }) },
    batch() {
      const staged: string[] = [];
      return {
        update(ref: string, data: { isResolved: boolean }) {
          assert.equal(data.isResolved, true);
          staged.push(ref);
        },
        delete: (ref: string) => staged.push('delete:' + ref),
        async commit() {
          if (++attempt === failAt) throw new Error('commit failed');
          writes.push(staged);
        },
      };
    },
  } as unknown as Firestore;
  return { db, writes };
}

test('batch uses the same filter for global and user logs and only updates unresolved rows', async () => {
  const { db, writes } = fakeStore(1);
  const counts: number[] = [];
  await applyCrashBatch(db, 'resolve', 'socket', n => counts.push(n));
  assert.deepEqual(writes, [['global-0', 'user-1']]);
  assert.deepEqual(counts, [2]);
  await applyCrashBatch(db, 'delete', 'socket', n => counts.push(n));
  assert.deepEqual(writes[1], ['delete:global-0', 'delete:user-1', 'delete:user-3']);
  await applyCrashBatch(db, 'resolve', 'mqtt', () => assert.fail('empty batch'));
  assert.equal(writes.length, 2);
});

test('large batches only count committed chunks if the next commit fails', async () => {
  const { db, writes } = fakeStore(801, 2);
  const counts: number[] = [];
  await assert.rejects(applyCrashBatch(db, 'resolve', 'socket', n => counts.push(n)), /commit failed/);
  assert.deepEqual(counts, [400]);
  assert.equal(writes.length, 1);
  assert.equal(writes[0].length, 400);
});
