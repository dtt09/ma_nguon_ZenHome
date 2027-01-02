import { createHash, randomUUID } from 'node:crypto';
import { execFile } from 'node:child_process';
import { readFile, readdir, lstat } from 'node:fs/promises';
import { join } from 'node:path';
import { promisify } from 'node:util';
import type { Database } from 'sqlite3';
import { displayLabel } from './activityContext';
import { appendActivity, type ActivityEvent } from './adminActivity';

const runGit = promisify(execFile);
const sha = /^[a-f0-9]{7,40}$/;
const digest = (value: string) => createHash('sha256').update('deployment:' + value).digest('hex');
const inWindow = (ms: number, now: number) => Number.isSafeInteger(ms) && ms <= now && ms > now - 30 * 86_400_000;
const platform = process.platform === 'win32' ? 'Windows' : process.platform === 'darwin' ? 'macOS' : 'Linux';
const releaseName = (id?: string) => id && sha.test(id) ? 'Bản ' + id.slice(0, 8) : 'Bản chạy cục bộ';
const serverName = () => displayLabel(process.env.ZENHOME_SERVER_LABEL) || platform + ' · máy chủ';

function runtimeEvent(kind: 'start' | 'stop' | 'exit', release: string, run: string, time: number, status: number): ActivityEvent {
  return {
    action: kind === 'start' ? 'deployment.start' : kind === 'stop' ? 'deployment.stop' : 'deployment.exit',
    status, recordedAt: time, durationMs: 0, importKey: digest(kind + ':' + release + ':' + run),
    actor: { name: 'ZenHome IoT', role: 'system', machine: serverName(), method: 'runtime', target: releaseName(release) },
  };
}

// %gn is the local reflog identity. Never infer a push from the commit time, a fetch or the commit author's name.
export function gitEvents(text: string, type: 'push' | 'commit', now: number): ActivityEvent[] {
  const output: ActivityEvent[] = [];
  for (const line of text.split(/\r?\n/)) {
    const parts = line.split('\t');
    const [revision, stamp, actor, operation] = parts;
    if (!/^[a-f0-9]{40}$/.test(revision)) continue;
    const push = type === 'push';
    if (push ? parts.length !== 4 || operation !== 'update by push' : parts.length !== 3) continue;
    const seconds = (push ? /^refs\/remotes\/origin\/main@\{(\d{9,11})\}$/ : /^(\d{9,11})$/).exec(stamp)?.[1];
    const recordedAt = Number(seconds) * 1000;
    if (!inWindow(recordedAt, now)) continue;
    output.push({
      action: push ? 'deployment.push' : 'deployment.commit', status: 200, recordedAt, durationMs: 0,
      importKey: digest(type + ':' + revision + ':' + recordedAt),
      actor: { name: displayLabel(actor) || 'Người dùng Git', role: 'system', method: 'git',
        machine: push ? platform + ' · Git cục bộ' : 'Git · chưa rõ máy', target: 'main · ' + revision.slice(0, 8) },
    });
  }
  return output;
}

// Read only the launcher's fixed event fields, never import console lines, paths, arguments or environment values.
export function supervisorEvents(text: string, now: number): ActivityEvent[] {
  const result: ActivityEvent[] = [];
  let release = '', run = '';
  for (const line of text.split(/\r?\n/)) {
    if (line.length > 500) continue;
    let event;
    try { event = JSON.parse(line); } catch { continue; }
    if (typeof event?.time !== 'string') continue;
    const time = Date.parse(event.time);
    if (!Number.isSafeInteger(time)) continue;
    if (event.event === 'starting' && typeof event.id === 'string' && sha.test(event.id)) {
      release = event.id;
      run = typeof event.run === 'string' && /^run-[A-Za-z0-9]{6}$/.test(event.run) ? event.run : String(time);
      continue;
    }
    if (!release || !run || !inWindow(time, now)) continue;
    if (event.event === 'http.ready') result.push(runtimeEvent('start', release, run, time, 200));
    if (event.event === 'exit') {
      const clean = event.code === 0;
      result.push(runtimeEvent(clean ? 'stop' : 'exit', release, run, time, clean ? 200 : 503));
    }
  }
  return result;
}

async function gitHistory(repo: string, now: number) {
  // Only a configured local worktree is queried. No remote command or user-controlled ref is accepted.
  const env = Object.fromEntries(Object.entries(process.env).filter(([key]) =>
    /^(path|pathext|systemroot|windir|temp|tmp|home|userprofile|localappdata|programfiles|programdata)$/i.test(key)));
  const git = async (...args: string[]) => (await runGit('git', ['--no-pager', ...args], {
    cwd: repo, env: { ...env, GIT_TERMINAL_PROMPT: '0', GIT_OPTIONAL_LOCKS: '0' },
    windowsHide: true, timeout: 6000, maxBuffer: 384 * 1024, encoding: 'utf8',
  })).stdout;
  const ref = 'refs/remotes/origin/main';
  const commits = await git('log', '-150', '--no-show-signature', '--no-notes', '--format=%H%x09%ct%x09%cn', ref);
  const pushes = await git('reflog', 'show', '-150', '--date=unix', '--format=%H%x09%gD%x09%gn%x09%gs', ref);
  return [...gitEvents(commits, 'commit', now), ...gitEvents(pushes, 'push', now)];
}

async function runtimeHistory(directory: string, now: number) {
  const names = (await readdir(directory)).filter(name => /^service-(?:manual-\d{13}|\d{8}-\d{6})\.out\.log$/.test(name));
  const result: ActivityEvent[] = [];
  for (const name of names.sort().reverse().slice(0, 100)) {
    const path = join(directory, name);
    const stat = await lstat(path);
    if (!stat.isFile() || stat.isSymbolicLink() || stat.size > 512 * 1024 || stat.mtimeMs < now - 30 * 86_400_000) continue;
    result.push(...supervisorEvents(await readFile(path, 'utf8'), now));
  }
  return result;
}

export function createDeploymentJournal(database: () => Database, options: {
  repo?: string; directory?: string; release?: string; runId?: string;
} = {}) {
  const id = options.release && sha.test(options.release) ? options.release : '';
  const run = options.runId && /^run-[A-Za-z0-9]{6}$/.test(options.runId) ? options.runId : randomUUID();
  const state = { git: options.repo ? 'starting' : 'disabled', runtime: 'starting', checkedAt: 0, release: id.slice(0, 8) };
  let current: Promise<void> | undefined;
  let started = false, stopped = false;
  let timer: ReturnType<typeof setInterval> | undefined;

  async function collect() {
    const now = Date.now();
    const items: ActivityEvent[] = [];
    if (options.repo) {
      try { items.push(...await gitHistory(options.repo, now)); state.git = 'ready'; }
      catch { state.git = 'unavailable'; }
    }
    if (options.directory) {
      try { items.push(...await runtimeHistory(options.directory, now)); state.runtime = 'ready'; }
      catch { state.runtime = 'unavailable'; }
    }
    for (const item of items.sort((a, b) => a.recordedAt - b.recordedAt)) {
      if (stopped) break;
      await appendActivity(database(), item);
    }
    state.checkedAt = now;
  }
  function refresh() {
    if (!current) current = collect().catch(() => {
      state.runtime = 'unavailable';
      if (options.repo) state.git = 'unavailable';
    }).finally(() => { current = undefined; });
    return current;
  }
  async function start() {
    if (started) return;
    started = true;
    try {
      await appendActivity(database(), runtimeEvent('start', id, run, Date.now(), 200));
      state.runtime = 'ready';
    } catch { state.runtime = 'unavailable'; }
    if (options.repo || options.directory) {
      await refresh();
      if (!stopped) {
        timer = setInterval(() => { void refresh(); }, 5 * 60_000);
        timer.unref();
      }
    }
  }
  async function stop() {
    if (!started || stopped) return;
    stopped = true;
    clearInterval(timer);
    await current;
    try { await appendActivity(database(), runtimeEvent('stop', id, run, Date.now(), 200)); }
    catch { state.runtime = 'unavailable'; }
  }
  return { start, stop, refresh, status: () => ({ ...state }) };
}
