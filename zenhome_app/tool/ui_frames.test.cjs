'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const {collect, summarize} = require('./ui_frames.cjs');
const batch = (frames, other = {}) => 'I/flutter: ZH_UI_V1 ' +
  JSON.stringify({id: 1, hz: 60, offset: 0, count: frames.length, frames, ...other});
const a = [0, 16666, 12000, 340];
const b = [16667, 16667, 22000, 120];

test('retains numeric frames only, in complete ordered batches', () => {
  const data = collect(['ignored', batch([a], {count: 2, extra: 'ignored'}),
    batch([b], {count: 2, offset: 1})].join('\n'));
  assert.deepEqual(data, [{id: 1, hz: 60, count: 2, frames: [a, b]}]);
  assert.deepEqual(summarize(data), {hz: 60, gestures: 1, frames: 2,
    buildP95ms: 16.667, rasterP95ms: 22, vsyncOverheadP95ms: 0.34,
    buildOver: 1, rasterOver: 1, eitherOver: 1});
});

test('derives budget from refresh rate and does not add parallel stages', () => {
  const at60 = collect(batch([[0, 9000, 9000, 0]]));
  const at120 = collect(batch([[0, 9000, 9000, 0]], {hz: 120}));
  assert.equal(summarize(at60).eitherOver, 0);
  assert.equal(summarize(at120).eitherOver, 1);
  assert.throws(() => summarize([...at60, ...at120]), /refresh rate/);
});

test('rejects partial, repeated, malformed, empty and unordered samples', () => {
  assert.throws(() => collect(batch([a], {count: 2})), /Incomplete/);
  assert.throws(() => collect(batch([a]) + '\n' + batch([a])), /repeated/);
  assert.throws(() => collect(batch([[0, -4, 3, 1]])), /Invalid/);
  assert.throws(() => collect(batch([a, a])), /unordered/);
  assert.throws(() => summarize(collect(batch([]))), /No rendered/);
});

test('nearest-rank P95 is pooled across frames, never across idle gaps', () => {
  const rows = Array.from({length: 19}, (_, i) => [i * 17000, (i + 1) * 1000, 1000, 0]);
  const samples = collect(batch(rows) + '\n' + batch([[0, 99999, 500, 1]], {id: 4}));
  assert.equal(summarize(samples).buildP95ms, 19);
  assert.equal(summarize(samples).gestures, 2);
});
