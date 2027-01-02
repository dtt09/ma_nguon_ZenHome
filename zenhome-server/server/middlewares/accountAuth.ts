import type { Request, Response, NextFunction } from 'express';
import { permitsTeamRequest, type AdminAccountStore, type TeamIdentity } from '../core/adminAccounts';
import { describeActor } from '../core/activityContext';
import type { ActivityEvent } from '../core/adminActivity';

export function teamLabel(account: TeamIdentity) {
  // Keep the unique login even when a long display name needs shortening in the journal.
  const room = 64 - account.username.length - 3;
  return Array.from(account.displayName).slice(0, room).join('') + ' · ' + account.username;
}

export function createAccountAuth(store: AdminAccountStore, record: (event: ActivityEvent) => Promise<void>) {
  return async (token: string, req: Request, res: Response, next: NextFunction) => {
    res.set('Cache-Control', 'private, no-store');
    try {
      const team = await store.lookup(token);
      if (!team) return res.status(401).json({ success: false, error: 'Phiên đã hết hạn hoặc bị thu hồi.' });
      req.user = { uid: 'team:' + team.id, role: 'admin', authMethod: 'account',
        displayName: teamLabel(team), adminMachine: team.machine, team, authenticatedAt: team.authenticatedAt, expiresAt: team.expiresAt };
      req.authToken = token;
      if (!permitsTeamRequest(team.role, req.method, req.originalUrl, team.permissions, team.canManageAdmins)) {
        if (!res.locals.activityObserved) {
          void record({ action: 'team.denied', status: 403, recordedAt: Date.now(), durationMs: 0,
            actor: describeActor(req.user, req.get('user-agent')) });
        }
        return res.status(403).json({ success: false, error: 'Tài khoản không có quyền thực hiện thao tác này.' });
      }
    } catch {
      return res.status(503).json({ success: false, error: 'Chưa thể kiểm tra phiên quản trị.' });
    }
    next();
  };
}
