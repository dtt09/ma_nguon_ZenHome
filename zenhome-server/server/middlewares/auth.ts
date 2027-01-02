import { createAdminAccounts, isTeamToken, type TeamSession } from '../core/adminAccounts';
import { getDb } from '../core/database';
import { adminActivity } from './adminActivity';
import { createAccountAuth } from './accountAuth';
import { displayLabel, type ActorMethod } from '../core/activityContext';
import { Request, Response, NextFunction } from 'express';
import crypto from 'crypto';
import { getAuth } from '../core/firebase';
import { primaryForUid } from '../utils/firestoreHelper';
import { verifyAdminJwt, isTokenRevoked } from '../core/passkeyService';

export function safeCompare(a: string, b: string): boolean {
  if (!a || !b) return false;
  const bufA = Buffer.from(a);
  const bufB = Buffer.from(b);
  if (bufA.length !== bufB.length) return false;
  return crypto.timingSafeEqual(bufA, bufB);
}

export interface AuthenticatedUser {
  uid: string;
  email?: string;
  accountId?: string;
  displayName?: string;
  authMethod?: ActorMethod;
  authenticatedAt?: number;
  passkeyId?: string;
  passkeyName?: string;
  team?: TeamSession;
  adminMachine?: string;
  expiresAt?: number;
  role: 'admin' | 'user';
}

declare global {
  namespace Express {
    interface Request {
      user?: AuthenticatedUser;
      /** The credential extracted from the current request headers only. */
      authToken?: string;
    }
  }
}

export const ADMIN_SECRET = process.env.ADMIN_API_SECRET?.trim() || '';
if (!ADMIN_SECRET) {
  console.warn('⚠️ [SECURITY WARNING] ADMIN_API_SECRET chưa được cấu hình trong .env! Vui lòng cấu hình khóa bảo mật.');
}

/**
 * Kiểm tra quyền truy cập đối tượng (Chống lỗ hổng IDOR / BOLA)
 * - Admin: Có toàn quyền trên toàn hệ thống
 * - Owner: Toàn quyền trên tài khoản của mình
 * - Member: Được phép nếu được Chủ nhà chia sẻ trong 'sharedWith' và không bị vô hiệu hóa
 */
export { checkUserPermission, checkOwnerOrAdminPermission } from '../core/accessPolicy';

export const adminAccounts = createAdminAccounts(getDb);
const authenticateAccount = createAccountAuth(adminAccounts, adminActivity.record);

export async function authenticateCredential(token: string): Promise<AuthenticatedUser | null> {
  if (!token || isTokenRevoked(token)) return null;
  if (ADMIN_SECRET && safeCompare(token, ADMIN_SECRET)) return { uid: 'admin', role: 'admin', authMethod: 'shared', authenticatedAt: Date.now() };
  // Named accounts must go through the HTTP allowlist, including when used on a socket.
  if (isTeamToken(token)) return null;
  const passkey = await verifyAdminJwt(token);
  if (passkey) return {
    uid: passkey.sub, role: 'admin', expiresAt: passkey.exp! * 1000,
    authenticatedAt: (passkey.iat ?? 0) * 1000, passkeyId: passkey.credentialId,
    authMethod: passkey.authMethod === 'passkey' ? 'passkey' : passkey.operatorName ? 'declared' : 'shared',
    displayName: displayLabel(passkey.operatorName), passkeyName: displayLabel(passkey.deviceName),
  };
  try {
    const decoded = await getAuth().verifyIdToken(token, true);
    const configured = process.env.ADMIN_EMAIL?.trim().toLowerCase();
    const admin = decoded.admin === true || decoded.role === 'admin'
      || Boolean(configured && decoded.email_verified && decoded.email?.toLowerCase() === configured);
    const profile = await primaryForUid(decoded.uid);
    return { uid: decoded.uid, role: admin ? 'admin' : 'user', email: decoded.email,
      accountId: profile?.id, expiresAt: decoded.exp * 1000, authenticatedAt: decoded.auth_time * 1000, authMethod: 'firebase',
      displayName: displayLabel(profile?.data?.displayName) || displayLabel(decoded.name) || displayLabel(profile?.id) };
  } catch {
    return null;
  }
}

function authenticate(adminOnly: boolean) {
  return async (req: Request, res: Response, next: NextFunction) => {
    if (adminOnly) res.set('Cache-Control', 'private, no-store');
    const auth = req.get('Authorization') || '';
    const token = (/^Bearer (\S+)$/i.exec(auth)?.[1] || req.get('x-api-key') || '').trim();
    const authorized: NextFunction = (err?: unknown) => {
      if (err) return next(err);
      if (res.locals.adminStepUp && req.user?.role === 'admin') return res.locals.adminStepUp(req, res, next);
      next();
    };
    if (isTeamToken(token) && !safeCompare(token, ADMIN_SECRET)) return authenticateAccount(token, req, res, authorized);
    const user = await authenticateCredential(token);
    if (!user) return res.status(401).json({ success: false, error: 'Thông tin xác thực không hợp lệ hoặc đã hết hạn.' });
    req.user = user;
    if (adminOnly && user.role !== 'admin') return res.sendStatus(403);
    req.authToken = token;
    authorized();
  };
}

export const requireAuth = authenticate(false);
export const requireAdminAuth = authenticate(true);

/**
 * Bí danh authenticateToken tương thích chuẩn JWT Middleware
 */
export const authenticateToken = requireAuth;

/**
 * Middleware kiểm tra vai trò người dùng (RBAC Role-Based Access Control)
 */
export const requireRole = (allowedRoles: string[]) => {
  return (req: Request, res: Response, next: NextFunction) => {
    if (!req.user) {
      return res.status(401).json({ success: false, error: 'Unauthorized: Chưa xác thực danh tính.' });
    }
    if (req.user.role === 'admin') {
      return next();
    }
    if (allowedRoles.includes(req.user.role)) {
      return next();
    }
    return res.status(403).json({ success: false, error: 'Forbidden: Bạn không có quyền thực hiện hành động này.' });
  };
};
