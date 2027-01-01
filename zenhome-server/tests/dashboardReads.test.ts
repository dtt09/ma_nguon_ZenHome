import assert from 'node:assert/strict';
import test from 'node:test';
import type { Request, Response } from 'express';
import { createDashboardReader, dashboardDevices, type DashboardReadIssue } from '../server/core/dashboardReads';

function snapshot(readIssues: DashboardReadIssue[] = []) {
  return { success: true, customers: [], databaseDocs: [], readIssues };
}

async function read(reader: { sync(req: Request, res: Response): Promise<void> }, force = false) {
  const result = { status: 200, headers: {} as Record<string, string>, body: {} as Record<string, unknown> };
  const request = { query: force ? { force: 'true' } : {}, headers: {} } as Request;
  const response = {
    set(name: string, value: string) { result.headers[name] = value; return this; },
    status(status: number) { result.status = status; return this; },
    json(body: Record<string, unknown>) { result.body = body; return this; },
  } as unknown as Response;
  await reader.sync(request, response);
  return result;
}

test('an empty database is a successful read with an explicit source and no browser cache', async () => {
  const reader = createDashboardReader(async () => snapshot(), '127.0.0.1:18189');
  const result = await read(reader);
  assert.equal(result.status, 200);
  assert.equal(result.headers['Cache-Control'], 'no-store');
  assert.equal(result.body.source, 'emulator');
  assert.deepEqual(result.body.readIssues, []);
  assert.deepEqual(result.body.databaseDocs, []);
  assert.equal(result.body.cached, false);
  assert.equal((await read(reader)).body.cached, true);
});

test('a partial refresh is returned once and removes the previous cached success', async () => {
  let reads = 0;
  const reader = createDashboardReader(async () => {
    reads++;
    return reads === 2 ? snapshot(['sessions', 'crash_logs']) : snapshot();
  }, '');
  await read(reader);
  const partial = await read(reader, true);
  assert.equal(partial.body.source, 'cloud');
  assert.equal(partial.status, 200);
  assert.deepEqual(partial.body.readIssues, ['sessions', 'crash_logs']);
  assert.equal(partial.body.cached, false);
  assert.equal((await read(reader)).body.cached, false);
  assert.equal(reads, 3);
  assert.equal((await read(reader)).body.cached, true);
});

test('read failures give a generic 503, clear the cache and allow immediate retry', async () => {
  let reads = 0;
  const reader = createDashboardReader(async () => {
    if (++reads === 2) throw new Error('internal provider details');
    return snapshot();
  }, '');
  await read(reader);
  const failed = await read(reader, true);
  assert.equal(failed.status, 503);
  assert.equal(failed.headers['Cache-Control'], 'no-store');
  assert.deepEqual(failed.body, { success: false, code: 'DATABASE_UNAVAILABLE', source: 'cloud' });
  assert.equal((await read(reader)).body.cached, false);
  assert.equal(reads, 3);
});

test('malformed device rows do not drop the home or shift valid fallback pins', () => {
  const issues = new Set<DashboardReadIssue>();
  assert.deepEqual(dashboardDevices(undefined, issues, null), []);
  assert.equal(issues.size, 0);
  const devices = dashboardDevices([null, 'bad', { name: 'Đèn', powerWatts: 0 }, { pin: {} }], issues, null);
  assert.equal(devices.length, 1);
  assert.equal(devices[0].id, 'dev_2');
  assert.equal(devices[0].pin, 2);
  assert.equal(devices[0].powerWatts, 0);
  assert.deepEqual(dashboardDevices({}, issues, null), []);
  assert.deepEqual([...issues], ['devices']);
});
