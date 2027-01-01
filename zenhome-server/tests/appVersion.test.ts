import assert from 'node:assert/strict';
import test from 'node:test';
import type { Firestore } from 'firebase-admin/firestore';
import { AppVersionError, saveAppVersion } from '../server/core/appVersion';

const defaults = Object.freeze({ latestVersion: '1.0', latestBuildNumber: 10, minBuildNumber: 1 });

// An in-memory transaction stages changes before commit, just like Firestore.
function versionStore(initial?: Record<string, unknown>, failCommit = false) {
  let data = initial;
  let revision = 0;
  const ref = {};
  const db = {
    collection: (name: string) => {
      assert.equal(name, 'system_config');
      return { doc: (id: string) => { assert.equal(id, 'app_version'); return ref; } };
    },
    runTransaction: async (callback: Function) => {
      let staged: Record<string, unknown> | undefined;
      const result = await callback({
        get: async () => ({
          data: () => data,
          updateTime: data && { seconds: 100, nanoseconds: revision },
        }),
        set: (target: unknown, next: Record<string, unknown>) => {
          assert.equal(target, ref);
          staged = next;
        },
      });
      if (failCommit) throw new Error('write failed');
      assert.ok(staged);
      data = staged;
      revision++;
      return result;
    },
  } as unknown as Firestore;
  return { db, read: () => data };
}

test('publishing preserves other fields and accepts deliberate empty text and false', async () => {
  const store = versionStore({ ...defaults, titleEn: 'Release', isForceUpdate: true, releaseNotesVi: 'old' });
  const saved = await saveAppVersion(store.db, defaults, {
    revision: '100.0', latestBuildNumber: 11, isForceUpdate: false, releaseNotesVi: '',
  });
  assert.deepEqual(saved, store.read());
  assert.equal(saved.titleEn, 'Release');
  assert.equal(saved.latestBuildNumber, 11);
  assert.equal(saved.isForceUpdate, false);
  assert.equal(saved.releaseNotesVi, '');
  assert.ok(saved.publishedAt);
  assert.equal('revision' in saved, false);
});

test('commit failure rejects without modifying the previous release or defaults', async () => {
  const current = Object.freeze({ ...defaults, latestBuildNumber: 20 });
  const store = versionStore(current, true);
  await assert.rejects(saveAppVersion(store.db, defaults, { latestBuildNumber: 21 }), /write failed/);
  assert.equal(store.read(), current);
  assert.equal(defaults.latestBuildNumber, 10);
});

test('two editors cannot overwrite each other, including on first publication', async () => {
  for (const initial of [undefined, defaults]) {
    const store = versionStore(initial);
    const revision = initial ? '100.0' : 'new';
    await saveAppVersion(store.db, defaults, { revision, latestBuildNumber: 11 });
    await assert.rejects(saveAppVersion(store.db, defaults, { revision, latestBuildNumber: 12 }),
      error => error instanceof AppVersionError && error.status === 409);
    assert.equal(store.read()?.latestBuildNumber, 11);
  }
});

test('invalid build numbers or an empty release do not modify the store', async () => {
  const store = versionStore(defaults);
  for (const request of [{}, { latestVersion: ' ' }, { latestBuildNumber: 0 },
    { latestBuildNumber: 2.5 }, { minBuildNumber: 11 }, { isForceUpdate: 'false' }]) {
    await assert.rejects(saveAppVersion(store.db, defaults, request),
      error => error instanceof AppVersionError && error.status === 400);
  }
  assert.equal(store.read(), defaults);
});
