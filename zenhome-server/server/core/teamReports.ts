import type { Firestore } from 'firebase-admin/firestore';
import { AccountError } from './adminAccounts';
import { redactLog } from './serverLog';

const idPattern = /^[A-Za-z0-9_-]{1,128}$/;
const reportStatus = (s: unknown) => s === 'investigating' || s === 'resolved' || s === 'open' ? s : null;
function when(value: unknown) {
  let time: unknown;
  if (typeof value === 'string') time = Date.parse(value);
  else if (typeof value === 'number') time = value;
  else if (value && typeof value === 'object' && 'toMillis' in value && typeof value.toMillis === 'function') time = value.toMillis();
  return typeof time === 'number' && time > 0 && time < 8.64e15 ? Math.trunc(time) : null;
}

export function createTeamReports(db: Firestore, invalidate: () => void) {
  async function read() {
    // Deliberately exclude account identity, contact fields, diagnostics and raw documents.
    const result = await db.collection('bug_reports').orderBy('createdAt', 'desc').limit(50)
      .select('title', 'description', 'status', 'createdAt', 'deviceModel').get();
    return result.docs.flatMap(doc => {
      const item = doc.data();
      const status = reportStatus(item.status ?? 'open');
      if (!idPattern.test(doc.id) || !status) return [];
      return [{ id: doc.id, status, title: redactLog(item.title, 120) || 'Phản hồi ứng dụng',
        description: redactLog(item.description, 800), deviceModel: redactLog(item.deviceModel, 64), createdAt: when(item.createdAt) }];
    });
  }

  async function update(id: string, data: { status?: unknown; expected?: unknown }) {
    const status = reportStatus(data?.status), expected = reportStatus(data?.expected);
    if (!idPattern.test(id) || !status || !expected || status === expected) {
      throw new AccountError(400, 'Mã phản hồi hoặc trạng thái không hợp lệ.');
    }
    const ref = db.collection('bug_reports').doc(id);
    await db.runTransaction(async transaction => {
      const doc = await transaction.get(ref);
      if (!doc.exists || (doc.get('status') ?? 'open') !== expected) {
        throw new AccountError(409, 'Phản hồi vừa thay đổi. Hãy tải lại danh sách.');
      }
      transaction.update(ref, { status });
    });
    invalidate();
  }
  return { read, update };
}
