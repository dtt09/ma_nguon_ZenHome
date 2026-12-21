// Generates a shareable Vietnamese report from Android SurfaceFlinger captures.
// node zenhome_app/tool/report_android_performance.cjs [--source DIR] [--legacy-dir DIR] [--render]
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const crypto = require('node:crypto');
const args = process.argv.slice(2);
const arg = (name, fallback) => args.includes(name) ? args[args.indexOf(name) + 1] : fallback;
const docs = path.resolve(__dirname, '../../docs');
const captureDir = path.resolve(arg('--source', path.join(os.tmpdir(), 'zenhome-screen-runs')));
const legacyDir = path.resolve(arg('--legacy-dir', os.tmpdir()));
const archivePath = path.join(docs, 'zenhome-hieu-nang-android.json');
const reportPath = path.join(docs, 'zenhome-hieu-nang-android.md');
const inventory = fs.readFileSync(path.join(docs, 'zenhome-giao-dien.html'), 'utf8')
  .match(/const screens = \[([\s\S]*?)\r?\n\];/)[1];
const screens = new Map([...inventory.matchAll(/^\s*\['([^']+)','([^']+)'/gm)].map(m => [m[1], m[2]]));
const hash = value => crypto.createHash('sha256').update(value).digest('hex').slice(0, 16);
const round = value => Math.round(value * 1000) / 1000;
const vi = (value, digits = 1) => new Intl.NumberFormat('vi-VN', {
  minimumFractionDigits: digits, maximumFractionDigits: digits,
}).format(value);
const phases = {
  before: 'APK đã phát hành · tần số tự động',
  after: 'APK cập nhật · tần số tự động',
  custom: 'APK cập nhật · đặt 120 Hz và bật ZenHome trong HyperOS',
  reapplied: 'APK cập nhật · bật lại tùy chọn tần số riêng của ZenHome',
};
const verbs = {
  scroll: 'Cuộn', 'scroll-up': 'Cuộn lên', 'scroll-down': 'Cuộn xuống',
  'swipe-left': 'Vuốt trái', 'swipe-right': 'Vuốt phải', 'swipe-up': 'Vuốt lên', 'swipe-down': 'Vuốt xuống',
  open: 'Mở màn hình', back: 'Quay lại', enter: 'Mở màn hình', return: 'Quay lại',
  'scroll-list': 'Cuộn danh sách', idle: 'Quan sát khi đứng yên',
  'home-picker': 'Mở bộ chọn nhà', 'return-tap': 'Chạm tab để quay về',
  'close-house-picker': 'Đóng bộ chọn nhà', connection: 'Mở thông tin kết nối',
  'close-connection': 'Đóng thông tin kết nối', filter: 'Chọn bộ lọc',
  'warm-tab': 'Mở lại tab đã tải', 'cold-start': 'Khởi động ứng dụng từ trạng thái đã dừng',
  'keyboard-open': 'Chạm ô nhập để mở bàn phím', 'keyboard-close': 'Thu bàn phím',
  'phone-tab': 'Chọn đăng ký bằng điện thoại', 'email-tab': 'Chọn đăng ký bằng email',
  'from-logout': 'Mở sau khi đăng xuất',
  'scroll-system': 'Cuộn đến mục hệ thống',
  'wifi-options': 'Mở tùy chọn Wi-Fi', 'reconfig-gate': 'Mở bước xác thực cấu hình lại Hub',
  'close-admin-check': 'Đóng xác thực quản trị', 'acknowledge-cancel': 'Đóng thông báo hủy',
  'feedback-sheet': 'Mở bảng phản hồi', 'close-feedback': 'Đóng bảng phản hồi',
  'add-form': 'Mở biểu mẫu thêm relay', 'close-add': 'Đóng biểu mẫu thêm relay',
  'add-temporary': 'Thêm relay thử nghiệm', 'save-addition': 'Lưu relay vừa thêm',
  'after-add': 'Trở về sau khi thêm relay', reopen: 'Mở lại màn hình',
  'reopen-saved': 'Mở lại danh sách đã lưu', 'scroll-to-temporary': 'Cuộn đến relay thử nghiệm',
  'remove-test-prompt': 'Mở xác nhận xóa relay thử nghiệm', 'delete-temporary': 'Xóa relay thử nghiệm',
  'save-removal': 'Lưu sau khi xóa',
  'after-removal': 'Quay lại sau khi xóa relay thử nghiệm',
  'open-reconfig-auth': 'Mở xác thực cấu hình lại Hub', 'reconfigure-hub': 'Chọn cấu hình lại Hub',
  'check-link': 'Kiểm tra kết nối', acknowledge: 'Xác nhận thông báo',
  'verify-cleanup': 'Mở xác thực để kiểm tra kết quả xóa', 'verify-removal': 'Mở danh sách kiểm tra kết quả xóa',
  'cleanup-list': 'Kiểm tra danh sách sau khi xóa', 'final-return': 'Trở về Cài đặt',
};
const aliases = {
  home: 'dashboard', utilities: 'scenes', notifications: 'notification_history',
  contact: 'update_email_phone', password: 'change_password', devices: 'logged_devices',
  forgot: 'forgot_password',
  members: 'member',
  admin: 'admin_login', history: 'version_changelog',
  wizard: 'wifi_setup', reconfig: 'hub_reconfig',
  hub: 'hub_reconfig', otp: 'otp_verification',
};
const statusNames = {
  ok: 'Hợp lệ', insufficient: 'Dưới 3 khung', 'history-gap': 'Thiếu lịch sử khung',
  'action-error': 'Thao tác lỗi', invalid: 'Dữ liệu không hợp lệ',
  'route-unconfirmed': 'Chưa xác nhận đúng màn hình',
};
function actionInfo(label) {
  const [screen, ...tail] = String(label).toLowerCase().split('.');
  if (!screens.has(screen)) return null;
  const action = tail.join('-').replace(/(?:[-_](?:repeat|(?:run|repeat|rep|r)?\d+))+$/, '');
  if (Object.hasOwn(verbs, action)) return [screen, action, verbs[action]];
  const from = /^(swipe-|tap-)?from-([a-z_]+)$/.exec(action);
  const source = from && screens.get(aliases[from[2]] || from[2]);
  if (source) return [screen, action, (from[1] === 'swipe-' ? 'Vuốt từ ' : 'Mở từ ') + source];
  // Unknown labels may contain personal data. Keep distinct gestures apart.
  return [screen, 'other-' + hash(action), 'Thao tác chưa phân loại'];
}
function validIntervals(values) {
  return Array.isArray(values) && values.every(n => typeof n === 'number' && Number.isFinite(n) && n > 0);
}
function normalizeCapture(raw, verified) {
  const info = actionInfo(raw.label);
  if (!info) return null;
  const [screen, action, description] = info;
  const times = Array.isArray(raw.timestampsNs) ? raw.timestampsNs : [];
  const gaps = times.slice(1).map((t, i) => Number(BigInt(t) - BigInt(times[i])) / 1e6);
  const valid = validIntervals(gaps);
  const status = valid && Object.hasOwn(statusNames, raw.status)
    ? (raw.status === 'ok' && times.length < 3 ? 'insufficient' : raw.status) : 'invalid';
  return {
    id: hash(JSON.stringify([raw.recordedAt, raw.label, raw.baselineNs, times])),
    screen, action, description, status: verified === false ? 'route-unconfirmed' : status,
    capturedAt: /^\d{4}-\d\d-\d\dT/.test(raw.recordedAt) ? raw.recordedAt : null,
    routeVerified: verified ?? null,
    capturedFrames: times.length, intervalsMs: valid ? gaps : [],
    windowMs: Number.isFinite(raw.windowMs) ? raw.windowMs : null,
    coverageMs: Number.isFinite(raw.coverageMs) ? round(raw.coverageMs) : null,
    displayHz: (raw.reportedDisplayHz || []).filter(n => Number.isFinite(n) && n > 0),
  };
}
function stats(groups) {
  const gaps = groups.flatMap(item => item.intervalsMs);
  if (!gaps.length) return null;
  const span = gaps.reduce((sum, gap) => sum + gap, 0);
  const sorted = [...gaps].sort((a, b) => a - b);
  const quantile = q => sorted[Math.ceil(q * sorted.length) - 1];
  return { n: gaps.length, span, hz: 1000 * gaps.length / span, p50: quantile(0.5), p95: quantile(0.95), max: sorted.at(-1) };
}
function loadData() {
  const archive = fs.existsSync(archivePath) ? JSON.parse(fs.readFileSync(archivePath, 'utf8')) :
    { schemaVersion: 1, device: 'REDMI Note 15 5G', android: '17', updatedVersion: '1.9.1+211', runs: [], tabComparisons: {} };
  if (args.includes('--render')) return archive;
  archive.gestureDisplaySetting = 'HyperOS ở chế độ tùy chỉnh 120 Hz, đã bật lại tùy chọn riêng cho ZenHome trước khi bắt đầu.';
  const runs = new Map(archive.runs.map(run => [run.id, run]));
  let ignored = 0;
  if (fs.existsSync(captureDir)) {
    const manifest = path.join(captureDir, 'verified.ndjson');
    const verified = new Map();
    if (fs.existsSync(manifest)) {
      for (const line of fs.readFileSync(manifest, 'utf8').trim().split(/\r?\n/).filter(Boolean)) {
        const item = JSON.parse(line);
        if (typeof item.verified === 'boolean') verified.set(path.basename(item.file), item.verified);
      }
    }
    for (const file of fs.readdirSync(captureDir).filter(file => file.endsWith('.json')).sort()) {
      const raw = JSON.parse(fs.readFileSync(path.join(captureDir, file), 'utf8'));
      const item = normalizeCapture(raw, verified.get(file) ?? (verified.size ? false : null));
      if (item) runs.set(item.id, item);
      else ignored++;
    }
  }
  if (ignored) console.warn(`${ignored} tệp chưa khớp danh mục màn hình.`);
  archive.runs = [...runs.values()].sort((a, b) => String(a.capturedAt).localeCompare(String(b.capturedAt)) || a.id.localeCompare(b.id));
  for (const phase of Object.keys(phases)) {
    const file = [`zenhome-tab-cadence-${phase}.json`, `zenhome-cadence-${phase}.json`]
      .map(name => path.join(legacyDir, name)).find(name => fs.existsSync(name));
    if (!file) continue;
    const source = JSON.parse(fs.readFileSync(file, 'utf8'));
    archive.tabComparisons[phase] = source.map(raw => {
      if (!['home', 'settings'].includes(raw.screen) || !Number.isInteger(raw.iteration) ||
          !validIntervals(raw.gaps) || raw.gaps.length !== Math.max(0, raw.frames - 1)) {
        throw Error('Dữ liệu chuyển tab sai định dạng.');
      }
      return { iteration: raw.iteration, screen: raw.screen === 'home' ? 'dashboard' : 'settings',
        capturedFrames: raw.frames, displayHz: Number.isFinite(raw.reported) ? [raw.reported] : [], intervalsMs: raw.gaps };
    });
  }
  return archive;
}
function table(headings, rows) {
  const row = fields => '| ' + fields.join(' | ') + ' |';
  return [row(headings), row(headings.map(() => '---')), ...rows.map(row)].join('\n');
}
function metricCells(summary) {
  return summary ? [summary.n, vi(summary.span / 1000, 3), vi(summary.hz), vi(summary.p50, 2), vi(summary.p95, 2), vi(summary.max, 2)] :
    ['—', '—', '—', '—', '—', '—'];
}
function rates(groups) {
  const values = [...new Set(groups.flatMap(run => run.displayHz))].sort((a, b) => a - b);
  return values.map(n => vi(n, Math.abs(n - Math.round(n)) < .05 ? 0 : 1)).join(' / ') || '—';
}
function render(data) {
  const all = data.runs;
  const valid = all.filter(run => run.status === 'ok');
  const measured = new Set(valid.map(run => run.screen));
  const historical = new Set(Object.values(data.tabComparisons).flat().filter(run => run.intervalsMs.length >= 2).map(run => run.screen));
  const withAny = new Set([...measured, ...historical]);
  const visited = new Set([...historical, ...all.filter(run => run.routeVerified).map(run => run.screen)]);
  const metricHeads = ['Khoảng khung', 'Thời gian (s)', 'FPS TB', 'P50 (ms)', 'P95 (ms)', 'Max (ms)'];
  const result = [
    '# Nhịp hiển thị của ZenHome trên Android',
    `Thiết bị **${data.device}**, Android ${data.android}. Bản cập nhật được khảo sát là **${data.updatedVersion}**. Đã xác nhận mở **${visited.size}/${screens.size} màn hình**. Có đủ dữ liệu tính FPS cho **${withAny.size}/${screens.size} màn hình** qua hai phương pháp. Phép đo theo từng thao tác có ${valid.length}/${all.length} lượt hợp lệ trên ${measured.size} màn hình.`,
  ];
  if (data.gestureDisplaySetting) result.push('Trong toàn bộ phép đo theo từng thao tác, ' + data.gestureDisplaySetting);
  const longerRuns = valid.map(run => ({run, metrics: stats([run])})).filter(x => x.metrics?.n >= 20);
  if (longerRuns.length) {
    const ordered = [...longerRuns].sort((a, b) => a.metrics.hz - b.metrics.hz);
    const slowest = ordered[0];
    const fastest = ordered.at(-1);
    const describe = x => `${vi(x.metrics.hz)} FPS khi ${x.run.description.toLocaleLowerCase('vi')} trên màn hình ${screens.get(x.run.screen)} (${x.metrics.n} khoảng, P95 ${vi(x.metrics.p95, 2)} ms)`;
    result.push(`Trong ${longerRuns.length} lượt có ít nhất 20 khoảng khung, nhịp trung bình thấp nhất là ${describe(slowest)}. Nhịp cao nhất là ${describe(fastest)}. Tần số SurfaceFlinger báo trong các lượt này là ${rates(longerRuns.map(x => x.run))} Hz.`);
  }
  result.push('## Kết quả theo màn hình',
    'Mỗi dòng gộp các lượt hợp lệ của cùng một thao tác. FPS trung bình bằng tổng số khoảng khung nhân 1.000, chia tổng thời gian các khoảng tính bằng mili giây. P50 và P95 là trung vị và phân vị 95 của toàn bộ khoảng khung trong dòng. Ở 120 Hz, một chu kỳ dài khoảng 8,33 ms. Cột Hz ghi tần số màn hình do SurfaceFlinger báo tại thời điểm lấy mẫu.');
  const groups = [];
  for (const [key, title] of screens) {
    const byAction = new Map();
    for (const run of all.filter(item => item.screen === key)) {
      if (!byAction.has(run.action)) byAction.set(run.action, []);
      byAction.get(run.action).push(run);
    }
    if (byAction.size === 0) {
      groups.push([title, historical.has(key) ? 'Xem phép đo chuyển tab bên dưới' : 'Chưa thu mẫu', '—', ...metricCells(null), '—', '—']);
      continue;
    }
    for (const matched of byAction.values()) {
      const good = matched.filter(item => item.status === 'ok');
      const totals = stats(good);
      const note = !totals ? statusNames[matched[0].status] :
        totals.n < 20 ? 'Ít hơn 20 khoảng' : good.length === 1 ? 'Một lượt' : '';
      groups.push([title, matched[0].description, `${good.length}/${matched.length}`, ...metricCells(totals),
        rates(matched), note || '—']);
    }
  }
  result.push(table(['Màn hình', 'Thao tác', 'Lượt đạt/tổng', ...metricHeads, 'Hz', 'Ghi chú'], groups));
  const limits = [
    ['scenes', 'Tab hiển thị “Hệ thống đang ngoại tuyến”. Nội dung ngữ cảnh và tự động hóa bị khóa trong phiên đo.'],
    ['member', 'Sau hơn 25 giây màn hình vẫn chỉ hiển thị tiêu đề và chỉ báo tải. Chưa đo được danh sách thành viên đã tải hoặc thao tác gửi lời mời.'],
    ['hub_reconfig', 'Đã mở biểu mẫu và cuộn nội dung. Chưa xác nhận việc áp dụng cấu hình trên phần cứng.'],
    ['wifi_setup', 'Đã mở bước 1 và kiểm tra kết nối. Ứng dụng báo “Chưa kết nối với Hub”, nên các bước 2 đến 4 chưa có số đo.'],
    ['reset_password', 'Đã mở sau khi xác minh OTP. Nội dung ngắn hơn chiều cao màn hình, nên hai lần vuốt dọc không cung cấp đủ khung hình để tính FPS cuộn.'],
    ['device_mapping', 'Sau xác thực quản trị, danh sách ban đầu có 5 relay. Đã thêm relay thử nghiệm, lưu cục bộ khi ngoại tuyến và mở lại để xác nhận relay xuất hiện. Sau khi xóa và lưu, lần mở thứ ba xác nhận mục thử đã biến mất và còn đúng 5 relay ban đầu. Hub đang ngoại tuyến trong suốt phép thử.'],
  ].filter(([id]) => all.some(run => run.screen === id));
  if (limits.length) result.push('## Phạm vi các luồng đã mở',
    table(['Màn hình', 'Trạng thái khi thao tác'], limits.map(([id, text]) => [screens.get(id), text])));
  const gates = [
    ['onboarding', 'Luồng giới thiệu dành cho lần mở đầu tiên. Phiên thử dùng ứng dụng đã thiết lập trên điện thoại.'],
    ['google_confirm', 'Cần đăng nhập Google bằng tài khoản chưa đăng ký với ZenHome.'],
    ['otp_verification', 'Cần đi đến bước ứng dụng gửi và nhận mã OTP.'],
    ['reset_password', 'Cần hoàn tất xác minh khôi phục tài khoản.'],
  ].filter(([id]) => !visited.has(id));
  if (gates.length) result.push('## Điều kiện vào các màn hình chưa quan sát',
    table(['Màn hình', 'Điều kiện theo luồng ứng dụng'], gates.map(([id, text]) => [screens.get(id), text])));
  result.push('## So sánh khi chuyển giữa Trang chủ và Cài đặt',
    'Mỗi cấu hình chạy tám lần chạm xen kẽ. Hai lần đầu được trình bày riêng vì việc khởi tạo có thể ảnh hưởng kết quả. Dữ liệu dùng hai ảnh chụp lịch sử SurfaceFlinger trước và sau lần chạm, có chờ khoảng 560 ms sau lệnh chạm. Khoảng chờ của ADB và cập nhật tự động trong ứng dụng có thể xuất hiện trong dãy khung. Riêng nhóm này không dùng cửa sổ giới hạn của phép đo theo từng thao tác.');
  const comparisons = [];
  for (const [phase, label] of Object.entries(phases)) {
    const runs = data.tabComparisons[phase] || [];
    for (const [name, select] of [
      ['Hai lượt đầu', r => r.iteration <= 2], ['Các lượt lặp', r => r.iteration > 2],
    ]) {
      const used = runs.filter(run => select(run) && run.intervalsMs.length >= 2);
      if (used.length) comparisons.push([label, name, used.length, ...metricCells(stats(used)), rates(used)]);
    }
  }
  result.push(table(['Cấu hình', 'Giai đoạn', 'Lượt', ...metricHeads, 'Hz'], comparisons));
  const tabRuns = Object.entries(data.tabComparisons).flatMap(([phase, runs]) =>
    runs.map(run => [phases[phase], run.iteration, screens.get(run.screen),
      ...metricCells(run.intervalsMs.length >= 2 ? stats([run]) : null), rates([run])]));
  if (tabRuns.length) result.push('<details><summary>Từng lượt chạm chuyển tab</summary>\n\n' +
    table(['Cấu hình', 'Lượt', 'Tab đến', ...metricHeads, 'Hz'], tabRuns) + '\n\n</details>');
  if (all.length) {
    result.push('## Chi tiết từng lần thao tác',
      'Cột thời gian trong bảng dưới là khoảng giữa khung đầu và khung cuối. Cột quan sát là thời điểm nhận lần đọc cuối, tính từ tín hiệu bắt đầu. Khi chỉ có một hoặc hai khung mới, báo cáo giữ số khung và để trống FPS.');
    const counts = new Map();
    const rows = all.map(run => {
      const group = run.screen + '.' + run.action;
      const n = (counts.get(group) || 0) + 1;
      counts.set(group, n);
      return [screens.get(run.screen), run.description, n, statusNames[run.status], run.capturedFrames,
        ...metricCells(run.status === 'ok' ? stats([run]) : null),
        `${run.coverageMs == null ? '—' : vi(run.coverageMs, 0)} / ${run.windowMs ?? '—'}`, rates([run])];
    });
    result.push(table(['Màn hình', 'Thao tác', 'Lượt', 'Trạng thái', 'Khung', ...metricHeads, 'Quan sát/cửa sổ (ms)', 'Hz'], rows));
  }
  result.push('## Cách đọc',
    'Trình thu lấy thời điểm khung của SurfaceView ZenHome thực sự xuất hiện trên màn hình. Số liệu đo từ khung mới đầu tiên đến khung mới cuối cùng. Khoảng chờ từ thao tác chạm đến khung đầu nằm ngoài phép tính. Màn hình tĩnh có thể ngừng gửi khung mới, khi đó nhiều khoảng trống là hành vi bình thường. Với ít hơn 20 khoảng, P95 thường chính là khoảng dài nhất.',
    'Mỗi thao tác chỉ kéo dài tối đa một giây ở phương pháp thu theo màn hình. Tần số 120 Hz trong cài đặt cho biết chế độ đã chọn. FPS trong bảng phản ánh nhịp nội dung thực sự xuất hiện trên thiết bị ở đúng đoạn được lấy mẫu. Độ bền hiệu năng khi chạy lâu hoặc khi máy nóng cần một phép đo dài hơn.',
    'Dữ liệu kèm theo giữ khoảng cách giữa các khung, trạng thái và các đại lượng phục vụ tính toán. Có thể tái tạo báo cáo từ dữ liệu đã lưu bằng `node zenhome_app/tool/report_android_performance.cjs --render`. [Dữ liệu đo](zenhome-hieu-nang-android.json) · [Danh mục màn hình](zenhome-giao-dien.html)');
  return result.join('\n\n') + '\n';
}
const data = loadData();
if (!args.includes('--render')) fs.writeFileSync(archivePath, JSON.stringify(data, null, 2) + '\n');
fs.writeFileSync(reportPath, render(data));
console.log(`${data.runs.length} lượt theo màn hình, ${Object.keys(data.tabComparisons).length} cấu hình chuyển tab.`);
