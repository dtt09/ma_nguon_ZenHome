import assert from 'node:assert/strict';
import { once } from 'node:events';
import { mkdir, mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import express from 'express';
import { mountWebAdmin } from '../server/core/webAdminRoutes';

test('direct WebAdmin links work below a hidden workspace directory', async t => {
  const fixture = await mkdtemp(join(tmpdir(), '.zenhome-dev-'));
  t.after(() => rm(fixture, { recursive: true, force: true }));
  const dist = join(fixture, 'zenhome-web', 'dist');
  const html = '<!doctype html><title>WebAdmin fixture</title>';
  await mkdir(join(dist, 'assets'), { recursive: true });
  await writeFile(join(dist, 'index.html'), html);
  await writeFile(join(dist, 'assets', 'app.js'), '/* fixture */');

  const app = express();
  mountWebAdmin(app, dist);
  const server = app.listen(0, '127.0.0.1');
  t.after(() => new Promise<void>((resolve, reject) => {
    server.close(error => error ? reject(error) : resolve());
  }));
  await once(server, 'listening');
  const address = server.address();
  assert.ok(address && typeof address !== 'string');
  const get = (path: string) => fetch('http://127.0.0.1:' + address.port + path, {
    redirect: 'error', signal: AbortSignal.timeout(5000), headers: { Connection: 'close' },
  });

  for (const route of ['/', '/admin', '/admin/overview', '/admin/database', '/admin/activity', '/admin/admins', '/admin/crashes?tab=all']) {
    const response = await get(route);
    assert.equal(response.status, 200, route);
    assert.equal(response.headers.get('content-security-policy'), "frame-ancestors 'none'");
    assert.equal(response.headers.get('x-frame-options'), 'DENY');
    assert.equal(response.headers.get('x-content-type-options'), 'nosniff');
    assert.match(response.headers.get('content-type') ?? '', /^text\/html/);
    assert.equal(await response.text(), html, route);
  }
  assert.equal(await (await get('/assets/app.js')).text(), '/* fixture */');
  for (const route of ['/api/not-found', '/public/not-found', '/render-heartbeat']) {
    const response = await get(route);
    assert.equal(response.status, 404, route);
    await response.text();
  }
});
