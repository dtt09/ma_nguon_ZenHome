import { createHash, createHmac, randomBytes, timingSafeEqual } from 'node:crypto';

type Direction = 'relay-v1' | 'state-v1';

export function signRelay(direction: Direction, topic: string, state: string, digest: string, ts = String(Date.now()), nonce = randomBytes(16).toString('hex')) {
  const message = [direction, topic, state, ts, nonce].join('\n');
  const sig = createHmac('sha256', Buffer.from(digest, 'hex')).update(message).digest('hex');
  return { v: 1, state, ts, nonce, sig };
}

export function verifyRelayState(topic: string, packet: any, digest: string, now: number): boolean {
  if (!packet || packet.v !== 1 || !['0', '1'].includes(packet.state) || typeof packet.ts !== 'string' || !/^\d{13}$/.test(packet.ts)
    || Math.abs(Number(packet.ts) - now) > 60_000 || typeof packet.nonce !== 'string' || !/^[a-f0-9]{32}$/.test(packet.nonce)
    || typeof packet.sig !== 'string' || !/^[a-f0-9]{64}$/.test(packet.sig) || !/^[a-f0-9]{64}$/.test(digest)) return false;
  const expected = signRelay('state-v1', topic, packet.state, digest, packet.ts, packet.nonce);
  return timingSafeEqual(Buffer.from(expected.sig, 'hex'), Buffer.from(packet.sig, 'hex'));
}

export function signHubAdmin(topic: string, command: object, digest: string, ts = String(Date.now()), nonce = randomBytes(16).toString('hex')) {
  const data = JSON.stringify(command);
  const hash = createHash('sha256').update(data).digest('hex');
  const sig = createHmac('sha256', Buffer.from(digest, 'hex')).update(['admin-v1', topic, hash, ts, nonce].join('\n')).digest('hex');
  return { v: 1, data, ts, nonce, sig };
}
