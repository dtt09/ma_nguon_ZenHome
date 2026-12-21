import { Router } from 'express';
import rateLimit from 'express-rate-limit';
import { getAuth } from 'firebase-admin/auth';
import { db } from '../../core/firebase';
import { requireAuth } from '../../middlewares/auth';
import { HomeError, sharedHomeConfig, validHomeDocumentId } from '../../core/homeMembership';

export const identityRouter = Router();
const limiter = rateLimit({windowMs: 15 * 60_000, limit: 12, standardHeaders: true, legacyHeaders: false});
const invalid = { error: 'invalid-credential' };

identityRouter.get('/session-homes', requireAuth, async (req, res) => {
  res.set('Cache-Control', 'no-store');
  const actor = req.user!;
  try {
    if (!actor.accountId) return res.status(404).json({ error: 'profile-unavailable' });
    const users = db.collection('users');
    const owned = await users.where('uid', '==', actor.uid).get();
    const primary = owned.docs.find(doc => doc.id === actor.accountId && doc.get('isSubHome') !== true);
    if (!primary) return res.status(403).json({ error: 'profile-unavailable' });
    const p = primary.data();
    const ownedHomes = owned.docs.map(doc => {
      const d = doc.data();
      const devices = (Array.isArray(d.devices) ? d.devices : []).filter(device =>
        device && typeof device.id === 'string' && typeof device.room === 'string').map(device => ({
        id: device.id, room: device.room, name: String(device.name ?? device.id),
        pin: Number.isInteger(device.pin) ? device.pin : 0, icon: String(device.icon ?? 'light')
      }));
      return { userId: doc.id, role: 'owner', ownerEmail: primary.id, isSubHome: doc.id !== primary.id,
        homeName: String(d.homeName ?? d.displayName ?? doc.id), homeIcon: String(d.homeIcon ?? 'home'),
        homeType: String(d.homeType ?? 'townhouse'), homeColor: String(d.homeColor ?? '#0F766E'),
        homeRules: Array.isArray(d.homeRules) ? d.homeRules.filter(v => typeof v === 'string') : [],
        macAddress: String(d.macAddress ?? ''), canEditAutomation: true, devices };
    }).sort((a, b) => Number(a.isSubHome) - Number(b.isSubHome));
    const ids = new Set([...(Array.isArray(p.sharedHomeIds) ? p.sharedHomeIds : []), p.ownerUsername]
      .filter(id => validHomeDocumentId(id) && !ownedHomes.some(home => home.userId === id)));
    const sharedHomes = [];
    for (const id of ids) {
      const doc = await users.doc(id).get();
      if (!doc.exists) continue;
      try {
        sharedHomes.push(sharedHomeConfig(actor, { id: doc.id, ref: doc.ref, data: doc.data()! }));
      } catch (error) {
        if (!(error instanceof HomeError) || error.status !== 403) throw error;
      }
    }
    return res.json({ uid: actor.uid, username: primary.id, profile: {
      email: typeof p.email === 'string' ? p.email : '', phoneNumber: typeof p.phoneNumber === 'string' ? p.phoneNumber : ''
    }, homes: [...ownedHomes, ...sharedHomes] });
  } catch {
    return res.status(503).json({ error: 'home-sync-unavailable' });
  }
});

// The alias is only disclosed after Firebase verifies the supplied password.
// The Flutter SDK still establishes the real session, including any additional factors.
identityRouter.post('/resolve-login', limiter, async (req, res) => {
  res.set('Cache-Control', 'no-store');
  const { identifier, password } = req.body ?? {};
  if (typeof identifier !== 'string' || identifier.length > 128 ||
      typeof password !== 'string' || !password || password.length > 4096) {
    return res.status(400).json(invalid);
  }
  const apiKey = process.env.FIREBASE_WEB_API_KEY;
  if (!apiKey) return res.status(503).json({error:'auth-service-unavailable'});
  let email: string | undefined;
  let uid: string | undefined;
  try {
    const auth = getAuth();
    if (/^\+[1-9]\d{7,14}$/.test(identifier)) {
      const account = await auth.getUserByPhoneNumber(identifier);
      if (!account.disabled) { email = account.email; uid = account.uid; }
    } else if (/^[\w-]+$/.test(identifier)) {
      const profile = await db.collection('users').doc(identifier).get();
      if (profile.data()?.uid && !profile.data()?.isSubHome) {
        const account = await auth.getUser(profile.get('uid'));
        if (!account.disabled) { email = account.email; uid = account.uid; }
      }
    }
    if (!email || !uid) return res.status(401).json(invalid);
    const response = await fetch('https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=' + encodeURIComponent(apiKey), {
      method: 'POST', headers: {'Content-Type':'application/json'}, redirect: 'error',
      body: JSON.stringify({email,password,returnSecureToken:true}), signal: AbortSignal.timeout(7500),
    });
    const result = await response.json() as {localId?:string; idToken?:string; mfaPendingCredential?:string};
    if (!response.ok || !((result.localId === uid && result.idToken) || result.mfaPendingCredential)) {
      return res.status(401).json(invalid);
    }
    return res.json({email});
  } catch (error) {
    if ((error as {code?: string})?.code === 'auth/user-not-found') return res.status(401).json(invalid);
    return res.status(503).json({error:'auth-service-unavailable'});
  }
});
