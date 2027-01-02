import { verifyAuthenticationResponse } from '@simplewebauthn/server';
import type { RequestHandler } from 'express';
import rateLimit from 'express-rate-limit';
import { createStepUp } from '../core/stepUp';
import { AccountError } from '../core/adminAccounts';
import { getEffectiveOrigins, getEffectiveRpID, getPasskeyById, updatePasskeyCounter } from '../core/passkeyService';
import { ADMIN_SECRET, adminAccounts, safeCompare } from './auth';
import { adminActivity, intrusion } from './adminActivity';

export const stepUp = createStepUp({
  record: adminActivity.record,
  rpId: req => getEffectiveRpID(req.get('host')),
  verify: async (req, mode, challenge) => {
    if (mode === 'account') {
      if (!req.authToken || !req.user?.team) return false;
      try { return await adminAccounts.verifyPassword(req.authToken, req.body?.password); }
      catch (err) { if (err instanceof AccountError) return false; throw err; }
    }
    if (mode === 'master') {
      const secret = req.body?.password;
      return typeof secret === 'string' && secret.length <= 1024 && safeCompare(secret, ADMIN_SECRET);
    }
    const id = req.user?.passkeyId;
    const response = req.body?.response;
    if (!id || !response || response.id !== id) return false;
    const key = await getPasskeyById(id);
    if (!key) return false;
    try {
      const checked = await verifyAuthenticationResponse({
        response, expectedChallenge: challenge, expectedOrigin: getEffectiveOrigins(req.get('origin')),
        expectedRPID: getEffectiveRpID(req.get('host')), requireUserVerification: true,
        credential: { id: key.id, publicKey: new Uint8Array(Buffer.from(key.publicKey, 'base64url')), counter: key.counter },
      });
      if (!checked.verified) return false;
      await updatePasskeyCounter(key.id, checked.authenticationInfo.newCounter);
      return true;
    } catch { return false; }
  },
});

// Install after the large-upload preflight, before any API router. Existing authorization always runs first.
export const protectAdminRequests: RequestHandler = (_req, res, next) => {
  const guard: RequestHandler = (request, response, proceed) => {
    if (!intrusion.stopSession(request, response)) stepUp.guard(request, response, proceed);
  };
  res.locals.adminStepUp = guard;
  next();
};
export const confirmationLimiter = rateLimit({
  windowMs: 5 * 60_000, limit: 8, skipSuccessfulRequests: true, standardHeaders: true, legacyHeaders: false,
  message: { success: false, error: 'Đã vượt giới hạn xác thực. Vui lòng thử lại sau 5 phút.' },
});
