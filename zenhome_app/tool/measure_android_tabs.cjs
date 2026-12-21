// Node 18+, Android platform-tools. Run with --help for usage.
const { execFileSync } = require('node:child_process');
const fs = require('node:fs');
const readline = require('node:readline/promises');
const { setTimeout: delay } = require('node:timers/promises');
const { Worker, workerData, parentPort, isMainThread } = require('node:worker_threads');
const { once } = require('node:events');
const { randomUUID } = require('node:crypto');
const path = require('node:path');
const os = require('node:os');

const packageName = 'com.example.zenhome_app';
const help = `Đo thao tác chuyển tab trên APK ZenHome đã cài, bằng ADB.
  node tool/measure_android_tabs.cjs
  node tool/measure_android_tabs.cjs --trace tabs.pftrace

Mở Trang chủ trên điện thoại. Nhấn Enter ở máy tính rồi chạm tab khi thấy tín hiệu.
Công cụ lấy thời điểm hiển thị thực từ SurfaceView của ZenHome trong tối đa một giây mỗi lượt.
Nhịp trung bình, P50/P95 và khoảng dài nhất tính từ các khung mới sau tín hiệu.
Chờ trước khung đầu và sau khung cuối nằm ngoài số đo. Các cập nhật khác trong cửa sổ vẫn được tính.
Chạm đúng một lần theo hướng dẫn. Để so lần đầu và lần lặp, bắt đầu ngay sau khi mở ứng dụng.
Tần số do SurfaceFlinger báo có thể thay đổi theo chính sách màn hình thích ứng.
Nếu HyperOS không xuất dữ liệu SurfaceView, --trace ghi 10 giây bằng Perfetto (Android 12+).
Mở tệp trong Perfetto và đối chiếu sự kiện Input với FrameTimeline/SurfaceFlinger.
Mức chi tiết theo từng SurfaceView phụ thuộc bản Android. Dùng ANDROID_SERIAL nếu có nhiều điện thoại.`;

function adb(args, options = {}) {
  return execFileSync('adb', args, {
    encoding: 'utf8', stdio: ['pipe', 'pipe', 'pipe'],
    maxBuffer: 16 * 1024 * 1024, timeout: 10000, windowsHide: true, ...options,
  });
}

function selectDevice() {
  const connected = adb(['devices']).split(/\r?\n/).map(line => line.trim().split(/\s+/))
    .filter(([, state]) => state === 'device').map(([serial]) => serial);
  const requested = process.env.ANDROID_SERIAL;
  if (requested && connected.includes(requested)) return requested;
  if (!requested && connected.length === 1) return connected[0];
  if (!connected.length) throw new Error('ADB chưa thấy điện thoại được cấp quyền. Kết nối USB và mở khóa điện thoại.');
  throw new Error('Chọn điện thoại được cấp quyền bằng biến ANDROID_SERIAL.');
}

function requireForeground(shell) {
  const focus = shell('dumpsys window displays').split(/\r?\n/)
    .find(line => line.includes('mCurrentFocus='))
    ?? shell('dumpsys activity activities').split(/\r?\n/)
      .find(line => /(?:mResumedActivity|topResumedActivity)\s*[:=]/.test(line));
  if (!focus?.includes(packageName + '/')) {
    throw new Error('Đưa ZenHome lên trước, mở Trang chủ và chạy lại.');
  }
}

function parseLatency(raw) {
  const lines = raw.trim().split(/\r?\n/);
  const periodNs = Number(lines[0]);
  const frames = [];
  for (const line of lines.slice(1)) {
    const row = /^\s*-?\d+\s+(\d+)\s+-?\d+\s*$/.exec(line);
    if (!row) continue;
    const present = BigInt(row[1]);
    // AOSP FrameTracker: actualPresentTime is the second column, INT64_MAX is pending.
    if (present > 0n && present < 9223372036854775807n) frames.push(present);
  }
  return { periodNs, frames: [...new Set(frames)].sort((a, b) => a < b ? -1 : 1) };
}

function summarize(timestamps) {
  if (timestamps.length < 3) return null;
  const intervals = timestamps.slice(1).map((t, i) => Number(t - timestamps[i]) / 1e6);
  const sorted = [...intervals].sort((a, b) => a - b);
  const percentile = value => sorted[Math.ceil(value * sorted.length) - 1];
  const round = value => Number(value.toFixed(2));
  return {
    intervals: intervals.length,
    meanPresentHz: round(1000 * intervals.length / intervals.reduce((a, b) => a + b, 0)),
    p50Ms: round(percentile(0.5)), p95Ms: round(percentile(0.95)),
    maxMs: round(sorted.at(-1)),
    intervalsAtLeast12_5Ms: intervals.filter(ms => ms >= 12.5).length,
  };
}

function getSurface(shell) {
  const candidates = shell('dumpsys SurfaceFlinger --list').split(/\r?\n/)
    .map(line => line.trim().replace(/^RequestedLayerState\{(.+?#\d+)(?:\s.*)?\}$/, '$1'))
    .filter(line => line.includes(packageName) && line.includes('SurfaceView'));
  const blast = candidates.filter(name => /\(BLAST\)#\d+$/.test(name));
  const probes = (blast.length === 1 ? blast : candidates).map(name => {
    // Quote the complete compositor-supplied layer name for the remote shell.
    const escaped = "'" + name.replaceAll("'", "'\"'\"'") + "'";
    const read = () => parseLatency(shell('dumpsys SurfaceFlinger --latency ' + escaped));
    read.layerName = name;
    return { read, sample: read() };
  }).filter(probe => probe.sample.frames.length > 0 || (blast.length === 1 && probe.sample.periodNs > 0));
  if (probes.length !== 1) {
    throw new Error('Không xác định được duy nhất một SurfaceView có mốc hiển thị. Dùng --trace tabs.pftrace.');
  }
  return probes[0].read;
}

async function sampleInWorker() {
  const { serial, windowMs, pollMs } = workerData;
  const shell = command => adb(['-s', serial, 'shell', command]);
  requireForeground(shell);
  const read = getSurface(shell);
  const baseline = read().frames.at(-1) ?? 0n;
  const startSignal = once(parentPort, 'message');
  parentPort.postMessage('ready');
  const [startNs] = await startSignal;
  const elapsed = () => Number(process.hrtime.bigint() - startNs) / 1e6;
  const frames = new Set();
  const reportedRates = new Set();
  let lastSeen = baseline;
  let coverageMs = 0;
  let polls = 0;
  let historyGap = false;
  while (elapsed() < windowMs) {
    const shot = read();
    const receivedMs = elapsed();
    // Keep only fences already observed by the deadline, even with a slow USB round-trip.
    if (receivedMs > windowMs) break;
    coverageMs = receivedMs;
    polls++;
    if (shot.periodNs > 0) reportedRates.add(Number((1e9 / shot.periodNs).toFixed(1)));
    if (lastSeen > 0n && shot.frames.length && shot.frames[0] > lastSeen) historyGap = true;
    for (const t of shot.frames) if (t > baseline) frames.add(t);
    if (shot.frames.length) lastSeen = shot.frames.at(-1);
    await delay(Math.min(pollMs, Math.max(0, windowMs - receivedMs)));
  }
  const times = [...frames].sort((a, b) => a < b ? -1 : 1);
  const intervalsMs = times.slice(1).map((t, i) => Number(t - times[i]) / 1e6);
  const spanMs = intervalsMs.reduce((sum, t) => sum + t, 0);
  const status = historyGap || spanMs > windowMs ? 'history-gap' : times.length < 3 ? 'insufficient' : 'ok';
  parentPort.postMessage({
    status, layer: read.layerName, baselineNs: String(baseline), windowMs, coverageMs, polls,
    reportedDisplayHz: [...reportedRates], timestampsNs: times.map(String), intervalsMs,
    summary: status === 'ok' ? summarize(times) : null,
  });
}

// The worker continues polling during synchronous ADB actions on the caller's thread.
// The callback should contain one input action. A callback longer than windowMs only
// contributes its first windowMs. Timestamps are decimal strings to preserve ns precision.
async function capture(label, action, options = {}) {
  const windowMs = options.windowMs ?? 750;
  const pollMs = options.pollMs ?? 50;
  if (!label || typeof action !== 'function') throw new TypeError('A label and action callback are required.');
  if (!Number.isFinite(windowMs) || windowMs <= 0 || windowMs > 1000 ||
      !Number.isFinite(pollMs) || pollMs <= 0 || pollMs >= windowMs) {
    throw new RangeError('Expected 0 < pollMs < windowMs <= 1000.');
  }
  const serial = options.serial ?? selectDevice();
  const worker = new Worker(__filename, { workerData: { serial, windowMs, pollMs } });
  try {
    await once(worker, 'message'); // The baseline has been read and the sampler is armed.
    const started = process.hrtime.bigint();
    const completed = once(worker, 'message');
    worker.postMessage(started);
    const actionResult = Promise.resolve().then(action).then(
      () => ({ wallMs: Number(process.hrtime.bigint() - started) / 1e6 }),
      error => ({ wallMs: Number(process.hrtime.bigint() - started) / 1e6, error }),
    );
    const [[sample], outcome] = await Promise.all([completed, actionResult]);
    const dir = path.resolve(options.outputDir ?? path.join(os.tmpdir(), 'zenhome-frames'));
    fs.mkdirSync(dir, { recursive: true });
    const stem = String(label).replace(/[^\p{L}\p{N}_-]+/gu, '-').slice(0, 60) || 'gesture';
    const file = path.join(dir, stem + '-' + randomUUID() + '.json');
    const result = { label, recordedAt: new Date().toISOString(), actionWallMs: outcome.wallMs, ...sample, path: file };
    if (outcome.error) { result.status = 'action-error'; result.summary = null; }
    fs.writeFileSync(file, JSON.stringify(result, null, 2), { flag: 'wx' });
    if (outcome.error) throw Object.assign(new Error('Action failed', { cause: outcome.error }), { capture: result });
    return result;
  } finally {
    await worker.terminate();
  }
}

function recordTrace(serial, file) {
  if (!file || fs.existsSync(file)) throw new Error('Chọn tên tệp .pftrace mới để ghi.');
  const config = `duration_ms: 10000
buffers { size_kb: 8192 fill_policy: RING_BUFFER }
data_sources { config { name: "android.surfaceflinger.frametimeline" } }
data_sources { config { name: "linux.process_stats" process_stats_config { scan_all_processes_on_start: true } } }
data_sources { config { name: "linux.ftrace" ftrace_config {
  atrace_categories: "gfx" atrace_categories: "view" atrace_categories: "input"
  atrace_apps: "com.example.zenhome_app"
} } }`;
  console.log('Trong 10 giây tới, đợi 1 giây rồi lần lượt chạm Tiện ích → Cài đặt → Trang chủ. Nghỉ 1 giây giữa các lần chạm.');
  // adb shell v2 with -T keeps binary stdout separate from remote stderr.
  const trace = adb(['-s', serial, 'shell', '-T', 'perfetto', '-c', '-', '--txt', '-o', '-'], {
    encoding: null, input: config, timeout: 20000,
  });
  if (trace.length < 16 || trace[0] !== 0x0a) throw new Error('Thiết bị chưa trả về vết Perfetto hợp lệ.');
  fs.writeFileSync(file, trace, { flag: 'wx' });
  console.log('Đã ghi ' + file);
}

async function main() {
  const args = process.argv.slice(2);
  if (args.includes('--help')) return console.log(help);
  if (args.length && !(args.length === 2 && args[0] === '--trace')) throw new Error(help);
  const serial = selectDevice();
  const shell = command => adb(['-s', serial, 'shell', command]);
  requireForeground(shell);
  const model = shell('getprop ro.product.model').trim();
  const version = shell('dumpsys package ' + packageName).match(/\bversionName=([^\s]+)/)?.[1];
  console.log('Thiết bị ' + model + ' · ZenHome ' + (version || '?'));
  if (args[0] === '--trace') return recordTrace(serial, args[1]);
  const terminal = readline.createInterface({ input: process.stdin, output: process.stdout });
  try {
    console.log('Bắt đầu ở Trang chủ. Chỉ chạm một lần khi có tín hiệu. Ngưỡng 12,5 ms = 1,5 chu kỳ ở 120 Hz.');
    for (let round = 1; round <= 2; round++) {
      for (const tab of ['Tiện ích', 'Cài đặt', 'Trang chủ']) {
        const label = tab + ' · lượt ' + round;
        await terminal.question('Chuẩn bị ' + label + '. Nhấn Enter rồi đợi tín hiệu. ');
        const run = await capture(label, () => console.log('CHẠM NGAY  ' + label), { serial, windowMs: 1000 });
        console.log({ status: run.status, summary: run.summary, reportedDisplayHz: run.reportedDisplayHz, path: run.path });
      }
    }
  } finally {
    terminal.close();
  }
}

if (!isMainThread && workerData?.serial && workerData?.windowMs && require.main === module) {
  sampleInWorker().catch(error => { process.nextTick(() => { throw error; }); });
} else if (require.main === module) {
  main().catch(error => {
    console.error(error.code === 'ENOENT' ? 'Cần Android platform-tools (adb) trên PATH.' : error.message);
    process.exitCode = 1;
  });
}
module.exports = { capture, parseLatency, summarize };
