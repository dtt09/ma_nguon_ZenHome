import { addLog, LogEntry } from './zenhomeState';

const originalLog = console.log;
const originalError = console.error;
const originalWarn = console.warn;
let isHooked = false;

// Never stringify whole requests, credentials or SDK responses into the operator feed.
function formatArgs(args: unknown[]) {
  return args.map(arg => arg instanceof Error ? arg.message :
    typeof arg === 'object' ? '[dữ liệu cấu trúc]' : String(arg)).join(' ');
}

/**
 * Tự động đồng bộ toàn bộ console.log, console.error từ server
 * vào hệ thống lưu trữ serverLogs và phát sóng thời gian thực qua WebSockets (Socket.io)
 * tới giao diện Website Admin
 */
export function setupLoggerHook() {
  if (isHooked) return;
  isHooked = true;

  console.log = function (...args: any[]) {
    if ((global as any).__IS_ADDLOG__) {
      originalLog.apply(console, args);
      return;
    }

    const msg = formatArgs(args);

    let level: LogEntry['level'] = 'info';
    if (/\[TIMEOUT\]|Lỗi|❌|\bError\b/.test(msg)) level = 'error';
    else if (/⚠|\[RETRY\]|\[SECURITY ALERT\]/.test(msg)) level = 'warn';
    else if (/✅|🚀|\[SUCCESS\]|đã kết nối thành công/.test(msg)) level = 'success';

    let tag: string = '[SYSTEM]';
    let cleanMsg = msg;
    const match = msg.match(/^\[(.*?)\]/);
    if (match) {
      tag = `[${match[1]}]`;
      cleanMsg = msg.replace(`[${match[1]}]`, '').trim();
    }

    addLog(tag, cleanMsg, level);
  };

  console.error = function (...args: any[]) {
    if ((global as any).__IS_ADDLOG__) {
      originalError.apply(console, args);
      return;
    }
    const msg = formatArgs(args);
    addLog('[ERROR]', msg, 'error');
  };

  console.warn = function (...args: any[]) {
    if ((global as any).__IS_ADDLOG__) {
      originalWarn.apply(console, args);
      return;
    }
    const msg = formatArgs(args);
    addLog('[BACKEND]', msg, 'warn');
  };
}
