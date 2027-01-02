import { Router, type Request, type RequestHandler, type Response } from 'express';
import rateLimit from 'express-rate-limit';
import { AccountError, isAccountOwner, managesAccounts, roleLabels, sessionRef, type AdminAccountStore } from '../../core/adminAccounts';
import type { createTeamReports } from '../../core/teamReports';
import type { ActivityAction } from '../../core/adminActivity';
import { teamLabel } from '../../middlewares/accountAuth';
import { observeActivity } from '../../middlewares/adminActivity';

type Dependencies = {
  store: AdminAccountStore;
  authorize: RequestHandler;
  reports: ReturnType<typeof createTeamReports>;
  observe?: typeof observeActivity;
};

function operation(req: Request): ActivityAction {
  switch (req.body?.operation) {
    case 'edit': return 'team.edit';
    case 'lock': return 'team.lock';
    case 'unlock': return 'team.unlock';
    case 'reset': return 'team.reset';
    case 'revokeSession': return 'team.revokeSession';
    case 'revokeAll': return 'team.revokeAll';
    default: return 'team.operation';
  }
}

const limited = (limit: number, skipSuccessfulRequests = false) => rateLimit({
  windowMs: 60_000, limit, skipSuccessfulRequests, standardHeaders: true, legacyHeaders: false,
  message: { success: false, error: 'Có quá nhiều yêu cầu. Hãy thử lại sau một phút.' },
});

function handle(work: (req: Request, res: Response) => Promise<void>): RequestHandler {
  return async (req, res) => {
    try { await work(req, res); }
    catch (err) {
      if (err instanceof AccountError) res.status(err.status).json({ success: false, error: err.message });
      else res.status(503).json({ success: false, error: 'Máy chủ chưa xử lý được yêu cầu. Hãy tải lại trước khi thử lại.' });
    }
  };
}

const managersOnly: RequestHandler = (req, res, next) => {
  if (managesAccounts(req.user)) next();
  else res.status(403).json({ success: false, error: 'Chỉ chủ hệ thống và admin cấp cao được chỉ định mới được quản lý admin.' });
};

export function createAdminAccountsRouter({ store, authorize, reports, observe = observeActivity }: Dependencies) {
  const router = Router();
  router.use((_req, res, next) => { res.set('Cache-Control', 'private, no-store'); next(); });
  router.post('/login', observe(req => req.body?.newPassword === undefined ? 'team.login' : 'team.activate'),
    limited(30), limited(8, true), handle(async (req, res) => {
      const result = await store.login(req.body, req.get('user-agent'));
      if (result.changeRequired) {
        // An activation challenge grants no access. Record only the completed login.
        res.locals.skipActivity = true;
      } else {
        req.user = { uid: 'team:' + result.account.id, role: 'admin', authMethod: 'account',
          displayName: teamLabel(result.account), adminMachine: result.machine, expiresAt: result.expiresAt };
      }
      res.json({ success: true, ...result });
    }));
  router.use(authorize);
  router.get('/me', (req, res) => {
    const account = req.user?.team;
    if (account) {
      const { id, username, displayName, role, expiresAt } = account;
      res.json({ success: true, account: { id, username, displayName, role, permissions: account.permissions, canManageAdmins: account.canManageAdmins }, expiresAt,
        machine: account.machine, sessionRef: sessionRef(account.sessionId) });
    } else if (isAccountOwner(req.user)) {
      res.json({ success: true, owner: true, expiresAt: req.user?.expiresAt });
    } else res.sendStatus(403);
  });
  router.post('/password', observe('team.password'), limited(6), handle(async (req, res) => {
    if (!req.user?.team || !req.authToken) throw new AccountError(403, 'Chỉ áp dụng cho tài khoản admin riêng.');
    await store.changePassword(req.authToken, req.body);
    res.json({ success: true });
  }));

  const support: RequestHandler = (req, res, next) => {
    const role = req.user?.team?.role;
    if (role === 'operations' || role === 'support' || isAccountOwner(req.user)) next();
    else res.sendStatus(403);
  };
  router.get('/reports', support, handle(async (_req, res) => {
    res.json({ success: true, reports: await reports.read() });
  }));
  router.patch('/reports/:id', observe('support.reportUpdate'), support, limited(30), handle(async (req, res) => {
    await reports.update(String(req.params.id), req.body);
    res.json({ success: true });
  }));

  router.get('/', managersOnly, handle(async (req, res) => {
    res.json({ success: true, ...await store.list(req.user?.team) });
  }));
  router.post('/', observe('team.create'), managersOnly, limited(12), handle(async (req, res) => {
    const result = await store.create(req.body, req.user?.team);
    if (result.canManageAdmins) res.locals.adminElevation = 'createSenior';
    res.locals.activityTarget = result.username + ' · ' + roleLabels[result.role];
    res.status(201).json({ success: true, ...result });
  }));
  router.patch('/:id', observe(operation), managersOnly, limited(40), handle(async (req, res) => {
    const { auditTarget, elevation, ...result } = await store.update(String(req.params.id), req.body, req.user?.team);
    res.locals.adminElevation = elevation;
    res.locals.activityTarget = auditTarget;
    res.json({ success: true, ...result });
  }));
  return router;
}
