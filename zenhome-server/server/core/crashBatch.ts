import type { Firestore, QueryDocumentSnapshot } from 'firebase-admin/firestore';

type CrashFilter = 'all' | 'socket' | 'mqtt';

export function matchesCrash(data: Record<string, unknown>, filter: CrashFilter): boolean {
  if (filter === 'all') return true;
  return [data.errorTitle, data.errorMessage].some(
    value => typeof value === 'string' && value.toLowerCase().includes(filter),
  );
}

/** Count only committed changes, including when a later collection fails to load. */
export async function applyCrashBatch(
  db: Firestore,
  action: 'resolve' | 'delete',
  filter: CrashFilter,
  onCommit: (count: number) => void,
) {
  const resolvedAt = new Date().toISOString();
  let batch = db.batch();
  let pending = 0;
  const flush = async () => {
    if (!pending) return;
    await batch.commit();
    onCommit(pending);
    pending = 0;
    batch = db.batch();
  };

  const processDocs = async (docs: QueryDocumentSnapshot[]) => {
    for (const doc of docs) {
      const data = doc.data();
      if (!matchesCrash(data, filter) || (action === 'resolve' && data.isResolved === true)) continue;
      if (action === 'delete') batch.delete(doc.ref);
      else batch.update(doc.ref, { isResolved: true, resolvedAt });
      if (++pending >= 400) await flush();
    }
  };

  await processDocs((await db.collection('crash_logs').get()).docs);
  const users = await db.collection('users').select().get();
  for (const user of users.docs) {
    await processDocs((await user.ref.collection('crash_logs').get()).docs);
  }
  await flush();
}
