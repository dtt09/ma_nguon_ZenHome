import test from 'node:test';
import assert from 'node:assert/strict';
import type { Firestore } from 'firebase-admin/firestore';
import { BackupFileError, collectBackupData, inspectBackup, restoreProfile } from '../server/core/backupSnapshot';

const id = 'ZENHOME_BACKUP_2027-01-01T02-00-00-000Z';
const createdAt = '2027-01-01T02:00:00.000Z';
const sentinel = 'personal-field-in-test';
const data = {
  users: [
    { id: 'home-1', uid: 'user-1', email: sentinel, subcollections: { history: [{ id: 'a', message: sentinel }, { id: 'b' }] } },
    { id: 'home-2', uid: null, subcollections: {} },
  ],
  server_schedules: [{ id: 's1' }],
  server_timers: [{ id: 't1' }],
};
const snapshot = { backupId: id, createdAt, totalDocuments: 6, data };
const bytes = (value: unknown) => Buffer.from(JSON.stringify(value));

test('preview checks all groups and reports counts without any document contents or ids', () => {
  const raw = bytes(snapshot);
  const { preview } = inspectBackup(raw, id);
  assert.deepEqual(preview.counts, { profiles: 2, related: 2, schedules: 1, timers: 1 });
  assert.equal(preview.totalDocuments, 6);
  assert.equal(preview.sizeBytes, raw.length);
  assert.equal(preview.missingUid, 1);
  assert.equal(preview.createdAt, createdAt);
  assert.match(preview.revision, /^[0-9a-f]{64}$/);
  assert.doesNotMatch(JSON.stringify(preview), /personal-field-in-test|home-1|user-1/);
  assert.deepEqual(inspectBackup(raw, id + '.json', preview.revision).data, data);
});

test('changed file bytes invalidate confirmation even when counts are unchanged', () => {
  const { preview } = inspectBackup(bytes(snapshot), id);
  const changed = bytes({ ...snapshot, createdAt: '2027-01-01T03:00:00.000Z' });
  assert.throws(() => inspectBackup(changed, id, preview.revision),
    (error: unknown) => error instanceof BackupFileError && error.status === 409);
});

test('reject incomplete or inconsistent backup files before restore', () => {
  const malformed = [
    Buffer.from('not JSON'), bytes(null), bytes({}), bytes({ ...snapshot, backupId: 'other' }),
    bytes({ ...snapshot, createdAt: 'not a date' }), bytes({ ...snapshot, totalDocuments: 7 }),
    bytes({ ...snapshot, data: { ...data, server_timers: undefined } }),
    bytes({ ...snapshot, data: { ...data, server_timers: {} } }),
    bytes({ ...snapshot, data: { ...data, users: [null] } }),
    bytes({ ...snapshot, data: { ...data, server_schedules: [{ id: 's1' }, { id: 's1' }] }, totalDocuments: 7 }),
    bytes({ ...snapshot, data: { ...data, users: [{ id: 'one', subcollections: { unknown: [] } }] }, totalDocuments: 3 }),
    bytes({ ...snapshot, data: { ...data, users: [{ id: 'one', subcollections: { history: [null] } }] }, totalDocuments: 4 }),
  ];
  for (const raw of malformed) {
    assert.throws(() => inspectBackup(raw, id), (error: unknown) => error instanceof BackupFileError && error.status === 422);
  }
});

function firestoreFixture(failAt?: string) {
  const queries: string[] = [];
  const query = (name: string) => ({
    orderBy(field: string, direction: string) {
      assert.equal(field, 'timestamp');
      assert.equal(direction, 'desc');
      return this;
    },
    limit(n: number) { assert.equal(n, 50); return this; },
    async get() {
      queries.push(name);
      if (failAt === name) throw new Error('unavailable');
      if (name === 'users') return { docs: [{
        id: 'home-1', ref: { collection: query }, get: () => 'user-1',
        data: () => ({ displayName: 'Sample', internal: sentinel }),
      }] };
      if (name === 'history' || name === 'server_timers') {
        return { docs: [{ id: name + '-row', data: () => ({ id: 'outdated-id', state: 1 }) }] };
      }
      return { docs: [] };
    },
  });
  return { db: { collection: query } as unknown as Firestore, queries };
}

test('the exporter and preview agree on document ids, selected profile fields and totals', async () => {
  const { db, queries } = firestoreFixture();
  const exported = await collectBackupData(db);
  assert.equal(exported.totalDocuments, 3);
  assert.equal(queries.length, 8);
  assert.equal(exported.data.server_timers[0].id, 'server_timers-row');
  assert.equal(JSON.stringify(exported).includes(sentinel), false);
  const result = inspectBackup(bytes({ backupId: id, createdAt, ...exported }), id);
  assert.deepEqual(result.preview.counts, { profiles: 1, related: 1, schedules: 0, timers: 1 });
});

test('a failed Firestore read rejects the export, including nested reads', async () => {
  for (const name of ['users', 'device_states', 'scenes', 'schedules', 'alerts', 'history', 'server_schedules', 'server_timers']) {
    const { db } = firestoreFixture(name);
    await assert.rejects(collectBackupData(db), /unavailable/, name);
  }
});

test('a large restore rechecks ownership before every chunk and counts only committed writes', async () => {
  const rows = Array.from({ length: 355 }, (_, i) => ({ id: String(i), name: 'Scene ' + i }));
  const user = { id: 'home', uid: 'first', displayName: 'Test', privateField: sentinel, subcollections: { scenes: rows } };
  let chunks = 0;
  const writes: unknown[] = [];
  const ref = { collection: () => ({ doc: (id: string) => id }) };
  const db = {
    collection: () => ({ doc: () => ref }),
    runTransaction: async (callback: (tx: unknown) => Promise<boolean>) => {
      chunks++;
      const tx = {
        get: async () => ({ exists: true, get: () => chunks === 1 ? 'first' : 'new-owner' }),
        update: (_ref: unknown, values: unknown) => writes.push(values),
        set: (_ref: unknown, values: unknown) => writes.push(values),
      };
      return callback(tx);
    },
  } as unknown as Firestore;
  assert.equal(await restoreProfile(db, user), 350);
  assert.equal(chunks, 2);
  assert.equal(writes.length, 350);
  assert.deepEqual(writes[0], { displayName: 'Test' });
  assert.deepEqual(writes[349], { name: 'Scene 348' });
  assert.equal(await restoreProfile(db, { ...user, uid: null }), 0);
  assert.equal(chunks, 2);
});
