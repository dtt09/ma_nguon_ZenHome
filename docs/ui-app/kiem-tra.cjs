
'use strict';

// Recompute the table without requiring Flutter, an emulator or an account.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {collect, summarize} = require('../../zenhome_app/tool/ui_frames.cjs');
const samples = JSON.parse(fs.readFileSync(path.join(__dirname, 'data', 'frames.json'), 'utf8'));
const repeat = (n, ...values) => Array.from({length: n}, () => values).flat();
const patterns = {
  tabs: repeat(4, 'utilities', 'settings', 'home'),
  'tab-swipe': repeat(4, 'utilities', 'home'),
  preset: repeat(6, '5', '30'),
  slider: repeat(4, 'right', 'left'),
};
const keys = (object, expected) => assert.deepEqual(Object.keys(object).sort(), [...expected].sort());
const median = numbers => {
  const sorted = [...numbers].sort((a, b) => a - b);
  const mid = Math.floor(sorted.length / 2);
  return sorted.length % 2 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
};

function checkGestures(gestures, labels, name) {
  assert.deepEqual(gestures.map(g => g.label), labels, name);
  for (const [i, g] of gestures.entries()) {
    keys(g, ['label', 'id', 'hz', 'count', 'frames']);
    assert.ok(Math.abs(g.hz - 60) < 0.01 && g.count > 0);
    if (i) assert.equal(g.id, gestures[i - 1].id + 1);
    collect('ZH_UI_V1 ' + JSON.stringify({...g, offset: 0}));
  }
}

function compare(sets) {
  const all = summarize(sets.flat());
  const runs = sets.map(summarize);
  const p95 = key => median(runs.map(run => run[key]));
  return {
    gestures: all.gestures, frames: all.frames,
    buildMs: p95('buildP95ms'), rasterMs: p95('rasterP95ms'),
    vsyncMs: p95('vsyncOverheadP95ms'), over: all.eitherOver,
    percent: +(100 * all.eitherOver / all.frames).toFixed(1),
  };
}

const checks = [];
const details = [];
keys(samples, ['main', 'ui']);
for (const [version, rounds] of Object.entries(samples)) {
  assert.equal(rounds.length, 3, version);
  rounds.forEach((round, index) => {
    keys(round, Object.keys(patterns));
    for (const [suite, labels] of Object.entries(patterns)) {
      const gestures = round[suite];
      checkGestures(gestures, labels, version + ' ' + suite);
      details.push({version, round: index + 1, suite, ...summarize(gestures)});
    }
  });
  for (const suite of Object.keys(patterns)) {
    const data = rounds.map(round => round[suite]);
    checks.push({version, suite, ...compare(data)});
  }
}
assert.equal(checks.reduce((n, row) => n + row.gestures, 0), 240);
// The counterbalanced swipe experiment is separate from the main benchmark.
const control = JSON.parse(fs.readFileSync(path.join(__dirname, 'data', 'vuot.json'), 'utf8'));
assert.deepEqual(control.map(g => g.version), ['main', 'ui', 'ui', 'main', 'ui', 'main', 'main', 'ui']);
const swipes = control.map(({version, gestures}, i) => {
  keys(control[i], ['version', 'gestures']);
  checkGestures(gestures, patterns['tab-swipe'], version + ' ' + (i + 1));
  return {pair: Math.floor(i / 2) + 1, version, ...summarize(gestures)};
});
const swipeSummary = ['main', 'ui'].map(version => ({
  version, ...compare(control.filter(g => g.version === version).map(g => g.gestures)),
}));
assert.equal(swipeSummary.reduce((n, row) => n + row.gestures, 0), 64);
if (process.argv.includes('--json')) console.log(JSON.stringify({summary: checks, runs: details, swipes, swipeSummary}, null, 2));
else {
  if (process.argv.includes('--runs')) console.table(details);
  console.table(checks);
  if (process.argv.includes('--runs')) console.table(swipes);
  console.log('Vuốt trang khi đảo thứ tự chạy');
  console.table(swipeSummary);
}
