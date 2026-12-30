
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
const median = numbers => [...numbers].sort((a, b) => a - b)[1];
const checks = [];
const details = [];
keys(samples, ['main', 'ui']);
for (const [version, rounds] of Object.entries(samples)) {
  assert.equal(rounds.length, 3, version);
  rounds.forEach((round, index) => {
    keys(round, Object.keys(patterns));
    for (const [suite, labels] of Object.entries(patterns)) {
      const gestures = round[suite];
      assert.deepEqual(gestures.map(g => g.label), labels, version + ' ' + suite);
      for (const [i, g] of gestures.entries()) {
        keys(g, ['label', 'id', 'hz', 'count', 'frames']);
        assert.ok(Math.abs(g.hz - 60) < 0.01 && g.count > 0);
        if (i) assert.equal(g.id, gestures[i - 1].id + 1);
        collect('ZH_UI_V1 ' + JSON.stringify({...g, offset: 0}));
      }
      details.push({version, round: index + 1, suite, ...summarize(gestures)});
    }
  });
  for (const suite of Object.keys(patterns)) {
    const data = rounds.map(round => round[suite]);
    const totals = summarize(data.flat());
    const runs = data.map(summarize);
    const p95 = key => median(runs.map(run => run[key]));
    checks.push({
      version, suite, gestures: totals.gestures, frames: totals.frames,
      buildMs: p95('buildP95ms'), rasterMs: p95('rasterP95ms'),
      vsyncMs: p95('vsyncOverheadP95ms'), over: totals.eitherOver,
      percent: +(100 * totals.eitherOver / totals.frames).toFixed(1),
    });
  }
}
assert.equal(checks.reduce((n, row) => n + row.gestures, 0), 240);
if (process.argv.includes('--json')) console.log(JSON.stringify({summary: checks, runs: details}, null, 2));
else {
  if (process.argv.includes('--runs')) console.table(details);
  console.table(checks);
}
