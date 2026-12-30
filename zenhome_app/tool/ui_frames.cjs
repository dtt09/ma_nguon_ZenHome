'use strict';

// Read only the numeric probe emitted by profile_ui.dart. Never persist logcat.
const {execFileSync} = require('node:child_process');
const fs = require('node:fs');

function collect(text) {
  const gestures = new Map();
  for (const line of text.split(/\r?\n/)) {
    const marker = line.indexOf('ZH_UI_V1 ');
    if (marker < 0) continue;
    const {id, hz, offset, count, frames} = JSON.parse(line.slice(marker + 9));
    if (!Number.isSafeInteger(id) || id < 1 || !Number.isFinite(hz) || hz <= 0 ||
        !Number.isSafeInteger(count) || count < 0 || count > 600 ||
        !Number.isSafeInteger(offset) || offset < 0 || !Array.isArray(frames) ||
        frames.some(row => !Array.isArray(row) || row.length !== 4 ||
          row.some(n => !Number.isSafeInteger(n) || n < 0))) {
      throw Error('Invalid frame data.');
    }
    const entry = gestures.get(id) ?? {id, hz, count, frames: []};
    if (entry.hz !== hz || entry.count !== count || offset !== entry.frames.length ||
        offset + frames.length > count) throw Error('Missing or repeated frame batch for gesture ' + id);
    entry.frames.push(...frames);
    gestures.set(id, entry);
  }
  for (const {id, count, frames} of gestures.values()) {
    if (frames.length !== count || (count && frames[0][0] !== 0) ||
        frames.some(([t], i) => i > 0 && t <= frames[i - 1][0])) {
      throw Error('Incomplete or unordered gesture ' + id);
    }
  }
  return [...gestures.values()];
}

function summarize(gestures) {
  if (!gestures.length) throw Error('No gestures. Wait 3 s after lifting your finger.');
  const hz = gestures[0].hz;
  if (gestures.some(g => g.hz !== hz)) throw Error('Group gestures by refresh rate.');
  const frames = gestures.flatMap(g => g.frames);
  if (!frames.length) throw Error('No rendered frames in this sample.');
  const budget = 1e6 / hz;
  const p95 = (column) => {
    const times = frames.map(row => row[column]).sort((a, b) => a - b);
    return times[Math.ceil(0.95 * times.length) - 1] / 1000;
  };
  return {
    hz, gestures: gestures.length, frames: frames.length,
    buildP95ms: p95(1), rasterP95ms: p95(2), vsyncOverheadP95ms: p95(3),
    buildOver: frames.filter(f => f[1] > budget).length,
    rasterOver: frames.filter(f => f[2] > budget).length,
    eitherOver: frames.filter(f => Math.max(f[1], f[2]) > budget).length,
  };
}

function capture() {
  const adb = (...args) => execFileSync('adb', ['-s', 'emulator-5570', ...args], {
    encoding: 'utf8', windowsHide: true, timeout: 15000, maxBuffer: 8 * 1024 * 1024,
  });
  if (adb('emu', 'avd', 'name').split(/\r?\n/)[0].trim() !== 'ZenHome_UI_API34') {
    throw Error('Expected ZenHome_UI_API34 on port 5570.');
  }
  const pid = adb('shell', 'pidof', 'com.example.zenhome_app.dev').trim();
  if (!/^\d+$/.test(pid)) throw Error('Open the Dev profile APK first.');
  return collect(adb('logcat', '-d', '-v', 'raw', '--pid=' + pid, '-s', 'flutter:I'));
}

module.exports = {collect, summarize, capture};
if (require.main === module) {
  try {
    const args = process.argv.slice(2);
    if (args.length && (args.length !== 2 || args[0] !== '--out')) {
      throw Error('Usage: node tool/ui_frames.cjs [--out new-capture.json]');
    }
    const samples = capture();
    if (!samples.length) throw Error('No probe records. Use tool/profile_ui.dart and wait 3 s after a gesture.');
    console.table(samples.map(g => g.count ? {id: g.id, ...summarize([g])} : {id: g.id, frames: 0}));
    if (args.length) fs.writeFileSync(args[1], JSON.stringify(samples) + '\n', {flag: 'wx'});
  } catch (error) {
    console.error(error.message);
    process.exitCode = 1;
  }
}
