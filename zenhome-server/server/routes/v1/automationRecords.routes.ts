import { observeActivity } from '../../middlewares/adminActivity';
import { Router } from 'express';
import { db } from '../../core/firebase';
import { canEditAutomation } from '../../core/accessPolicy';
import { isAutomationSection, recordInScope, validRecordPatch, validRecordValues } from '../../core/automationRecord';
import { requireAuth } from '../../middlewares/auth';

export const automationRecordsRouter = Router();

// Shared Flutter metadata has a different shape from the executable server schedules.
automationRecordsRouter.post('/:homeId/automation-record', observeActivity(req => req.body?.operation === 'delete' ? 'automation.remove' : 'automation.save'), requireAuth, async (req, res) => {
  const { section, id, operation, data } = req.body ?? {};
  const homeId = String(req.params.homeId);
  if (!isAutomationSection(section) || !/^[\w@.-]{1,128}$/.test(homeId) ||
      typeof id !== 'string' || !/^[\w-]{1,128}$/.test(id) ||
      !['set', 'update', 'delete'].includes(operation) ||
      (operation !== 'delete' && !validRecordPatch(section, data))) return res.sendStatus(400);
  const homeRef = db.collection('users').doc(homeId);
  const ref = homeRef.collection(section).doc(id);
  const status = await db.runTransaction(async tx => {
    const [snapshot, record] = await tx.getAll(homeRef, ref);
    const home = { id: homeId, ref: homeRef, data: snapshot.data() };
    if (!home.data || !canEditAutomation(req, home)) return 403;
    const previous = record.data();
    if (previous && !recordInScope(req, home, section, previous)) return 403;
    if (operation === 'delete') {
      if (record.exists) tx.delete(ref);
      return 204;
    }
    if (operation === 'update' && !previous) return 404;
    const next = operation === 'update' ? { ...previous, ...data } : { ...data };
    if (next.id !== undefined && next.id !== id) return 400;
    next.id = id;
    next.authorUid = previous?.authorUid || req.user!.uid;
    if (previous?.authorName) next.authorName = previous.authorName;
    if (!validRecordValues(section, next)) return 400;
    if (!recordInScope(req, home, section, next)) return 403;
    tx.set(ref, next);
    return 204;
  });
  res.sendStatus(status);
});
