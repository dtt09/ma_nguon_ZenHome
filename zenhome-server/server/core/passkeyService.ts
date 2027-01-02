import crypto from 'crypto';
import jwt from 'jsonwebtoken';
import {
  generateRegistrationOptions,
  verifyRegistrationResponse,
  generateAuthenticationOptions,
  verifyAuthenticationResponse,
} from '@simplewebauthn/server';
import type {
  RegistrationResponseJSON,
  AuthenticationResponseJSON,
  AuthenticatorTransport,
} from '@simplewebauthn/server';
import { dbAll, dbGet, dbRun } from './database';

function getJwtSecret(): string {
  const secret = process.env.JWT_ADMIN_SECRET?.trim();
  if (!secret || secret.length < 32) {
    throw new Error('JWT_ADMIN_SECRET must be configured with at least 32 characters.');
  }
  return secret;
}

const JWT_ISSUER = 'zenhome-server';
const JWT_AUDIENCE = 'zenhome-admin';
const JWT_EXPIRES_IN = '15m';

export interface AdminPasskeyRecord {
  id: string;
  name: string;
  publicKey: string;
  counter: number;
  deviceType: string;
  backedUp: number;
  transports: string | null;
  createdAt: string;
  lastUsedAt: string;
}

export interface AdminTokenPayload {
  sub: string;
  role: 'admin';
  authMethod: 'passkey' | 'master_session';
  exp?: number;
  iat?: number;
  credentialId?: string;
  deviceName?: string;
  operatorName?: string;
}

// ==========================================
// THỬ THÁCH BẢO MẬT (CHALLENGE STORE CÓ TTL)
// ==========================================
interface ChallengeItem {
  challenge: string;
  type: 'registration' | 'authentication';
  expiresAt: number;
}

const challenges = new Map<string, ChallengeItem>();

function cleanupChallenges() {
  const now = Date.now();
  for (const [id, item] of challenges.entries()) {
    if (item.expiresAt < now) {
      challenges.delete(id);
    }
  }
}

export function storeChallenge(challenge: string, type: 'registration' | 'authentication'): string {
  cleanupChallenges();
  const challengeId = crypto.randomBytes(16).toString('hex');
  challenges.set(challengeId, {
    challenge,
    type,
    expiresAt: Date.now() + 5 * 60 * 1000, // 5 phút hiệu lực
  });
  return challengeId;
}

export function retrieveChallenge(challengeId?: string, type?: 'registration' | 'authentication'): string | null {
  cleanupChallenges();
  // ZH-CRIT-08: Bắt buộc truyền challengeId chính xác, cấm lấy tùy tiện challenge bất kỳ từ RAM
  if (!challengeId || typeof challengeId !== 'string') {
    return null;
  }
  if (challenges.has(challengeId)) {
    const item = challenges.get(challengeId)!;
    challenges.delete(challengeId);
    if (!type || item.type === type) {
      return item.challenge;
    }
  }
  return null;
}

// ==========================================
// CƠ SỞ DỮ LIỆU SQLITE: QUẢN LÝ PASSKEY
// ==========================================
export async function getAllPasskeys(): Promise<AdminPasskeyRecord[]> {
  try {
    return await dbAll<AdminPasskeyRecord>(
      'SELECT id, name, publicKey, counter, deviceType, backedUp, transports, createdAt, lastUsedAt FROM admin_passkeys ORDER BY lastUsedAt DESC'
    );
  } catch (err: any) {
    console.warn('[PASSKEY] Lỗi đọc danh sách Passkey:', err.message);
    return [];
  }
}

export async function getPasskeyById(id: string): Promise<AdminPasskeyRecord | null> {
  try {
    const row = await dbGet<AdminPasskeyRecord>(
      'SELECT * FROM admin_passkeys WHERE id = ?',
      [id]
    );
    return row || null;
  } catch (err: any) {
    console.warn('[PASSKEY] Lỗi tìm Passkey theo ID:', err.message);
    return null;
  }
}

export async function savePasskey(p: AdminPasskeyRecord): Promise<void> {
  await dbRun(
    `INSERT INTO admin_passkeys (id, name, publicKey, counter, deviceType, backedUp, transports, createdAt, lastUsedAt)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
     ON CONFLICT(id) DO UPDATE SET
       name = excluded.name,
       counter = excluded.counter,
       deviceType = excluded.deviceType,
       backedUp = excluded.backedUp,
       transports = excluded.transports,
       lastUsedAt = excluded.lastUsedAt`,
    [p.id, p.name, p.publicKey, p.counter, p.deviceType, p.backedUp, p.transports, p.createdAt, p.lastUsedAt]
  );
}

export async function updatePasskeyCounter(id: string, newCounter: number): Promise<void> {
  const now = new Date().toISOString();
  await dbRun(
    'UPDATE admin_passkeys SET counter = ?, lastUsedAt = ? WHERE id = ?',
    [newCounter, now, id]
  );
}

export async function renamePasskey(id: string, newName: string): Promise<boolean> {
  const res = await dbRun('UPDATE admin_passkeys SET name = ? WHERE id = ?', [newName.trim(), id]);
  return res.changes > 0;
}

export async function deletePasskey(id: string): Promise<boolean> {
  const res = await dbRun('DELETE FROM admin_passkeys WHERE id = ?', [id]);
  return res.changes > 0;
}

export async function countPasskeys(): Promise<number> {
  try {
    const row = await dbGet<{ count: number }>('SELECT COUNT(*) as count FROM admin_passkeys');
    return row?.count || 0;
  } catch {
    return 0;
  }
}

// ==========================================
// CẤP PHÁT & KIỂM TRA ADMIN JWT (PASSKEY TOKEN)
// ==========================================
export function signAdminJwt(payload: { credentialId: string; deviceName: string }): string {
  // Short-lived access tokens limit exposure; credential state is checked again
  // during verification so deleting a passkey invalidates future sessions.
  return jwt.sign(
    {
      sub: 'admin',
      role: 'admin',
      authMethod: 'passkey',
      credentialId: payload.credentialId,
      deviceName: payload.deviceName,
    },
    getJwtSecret(),
    {
      expiresIn: JWT_EXPIRES_IN,
      issuer: JWT_ISSUER,
      audience: JWT_AUDIENCE,
    }
  );
}

export function signAdminSession(operatorName?: string): string {
  return jwt.sign({ sub: 'admin', role: 'admin', authMethod: 'master_session', ...(operatorName && { operatorName }) }, getJwtSecret(), {
    expiresIn: JWT_EXPIRES_IN, issuer: JWT_ISSUER, audience: JWT_AUDIENCE, jwtid: crypto.randomUUID(),
  });
}

export async function verifyAdminJwt(token: string): Promise<AdminTokenPayload | null> {
  try {
    if (isTokenRevoked(token)) {
      console.warn('[AUTH] ⛔ Từ chối Admin JWT: Token đã nằm trong Revocation List.');
      return null;
    }
    const decoded = jwt.verify(token, getJwtSecret(), {
      algorithms: ['HS256'],
      issuer: JWT_ISSUER,
      audience: JWT_AUDIENCE,
    }) as AdminTokenPayload & { credentialId?: string };
    if (decoded?.role === 'admin' && decoded.sub === 'admin' && decoded.authMethod === 'master_session') return decoded;
    if (decoded && decoded.role === 'admin' && decoded.authMethod === 'passkey' && decoded.sub === 'admin' && decoded.credentialId) {
      const credential = await getPasskeyById(decoded.credentialId);
      if (credential) return { ...decoded, deviceName: credential.name };
    }
  } catch {
    // Token không hợp lệ hoặc hết hạn
  }
  return null;
}

// ==========================================
// XÁC ĐỊNH RP ID VÀ ORIGIN PHÙ HỢP
// ==========================================
export function getEffectiveRpID(_hostHeader?: string): string {
  // Never reflect the request Host header into WebAuthn verification. Host is
  // attacker-controlled behind misconfigured proxies and would create a new RP.
  const configured = process.env.WEBAUTHN_RP_ID?.trim().toLowerCase();
  if (configured && /^[a-z0-9.-]+$/.test(configured)) return configured;
  return 'localhost';
}

// ZH-CRIT-08: Danh sách Whitelist cứng và từ cấu hình môi trường, cấm tự động phản chiếu reqOrigin
const ALLOWED_WEBAUTHN_ORIGINS = new Set<string>([
  'http://localhost:3000',
  'http://localhost:5000',
  'http://127.0.0.1:3000',
  'http://127.0.0.1:5000',
  'https://localhost:3000',
  'https://localhost:5000',
]);

export function getEffectiveOrigins(_reqOrigin?: string): string[] {
  const origins = new Set<string>();
  const configured = process.env.WEBAUTHN_ORIGINS?.trim() || process.env.APP_ORIGIN?.trim();
  if (configured && configured !== '*') {
    configured.split(',').map((origin) => origin.trim()).filter(Boolean).forEach((origin) => origins.add(origin));
  }
  if (origins.size === 0) {
    ALLOWED_WEBAUTHN_ORIGINS.forEach((origin) => origins.add(origin));
  }
  return Array.from(origins);
}

// ==========================================
// CƠ CHẾ THU HỒI TOKEN & XOAY VÒNG API KEY (KEY ROTATION & REVOCATION LIST)
// ==========================================
interface RevokedToken {
  hash: string;
  expiresAt: number;
}

const revokedTokensRegistry = new Map<string, RevokedToken>();
const MAX_REVOKED_TOKENS = 10000;

function tokenHash(tokenOrId: string): string {
  return crypto.createHash('sha256').update(tokenOrId.trim()).digest('hex');
}

function cleanupRevokedTokens(now = Date.now()): void {
  for (const [hash, item] of revokedTokensRegistry) {
    if (item.expiresAt <= now) revokedTokensRegistry.delete(hash);
  }
  while (revokedTokensRegistry.size > MAX_REVOKED_TOKENS) {
    const oldest = revokedTokensRegistry.keys().next().value as string | undefined;
    if (!oldest) break;
    revokedTokensRegistry.delete(oldest);
  }
}

/** Store only a digest and bound its lifetime to the access-token lifetime. */
export function revokeToken(tokenOrId: string, reason: string = 'logout_or_rotation', expiresAt = Date.now() + 60 * 60_000): void {
  if (!tokenOrId?.trim()) return;
  cleanupRevokedTokens();
  const hash = tokenHash(tokenOrId);
  revokedTokensRegistry.set(hash, { hash, expiresAt });
  console.log(`[AUTH REVOCATION] 🔒 Đã thu hồi token/key (Lý do: ${reason}, Hash: ${hash.slice(0, 12)}...)`);
}

export function isTokenRevoked(tokenOrId?: string): boolean {
  if (!tokenOrId?.trim()) return false;
  cleanupRevokedTokens();
  const hash = tokenHash(tokenOrId);
  return revokedTokensRegistry.has(hash);
}

export function getRevokedTokensCount(): number {
  cleanupRevokedTokens();
  return revokedTokensRegistry.size;
}
