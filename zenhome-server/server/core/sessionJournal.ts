import { createHmac } from 'node:crypto';
import type { Firestore } from 'firebase-admin/firestore';
import { displayLabel } from './activityContext';
import type { ActivityAction, ActivityEvent } from './adminActivity';

type Observation = { login: number; active?: boolean; trusted?: boolean };
type SessionInput = {
  path: string; seenAt: number; login: number;
  active?: boolean; trusted?: boolean; deviceName?: unknown; os?: unknown;
};

const month = 30 * 86_400_000;
const bool = (value: unknown) => typeof value === 'boolean' ? value : undefined;
const millis = (value: any) => {
  const n = typeof value?.toMillis === 'function' ? value.toMillis() : typeof value === 'number' ? value : 0;
  return Number.isSafeInteger(n) && n > 0 ? n : 0;
};

// Session records are not API commands. lastAccess pings, new FCM tokens and location updates are ignored.
export function sessionEvents(current: SessionInput, prior: Observation | undefined, name: string, key: string, now: number) {
  const events: ActivityEvent[] = [];
  const machine = [displayLabel(current.deviceName), displayLabel(current.os)].filter(Boolean).join(' · ') || 'Ứng dụng ZenHome';
  const add = (action: ActivityAction, recordedAt: number) => {
    if (!recordedAt || recordedAt < now - month || recordedAt > now + 60_000) return;
    const kind = action === 'access.untrustedLogin' ? 'access.appLogin' : action;
    events.push({
      recordedAt: Math.min(recordedAt, now), action, status: null, durationMs: 0,
      actor: { name, machine, role: 'member', method: 'session' },
      sessionKey: createHmac('sha256', key).update(JSON.stringify([current.path, recordedAt, kind])).digest('hex'),
    });
  };
  if (current.login && (!prior || current.login > prior.login)) {
    add(current.trusted === false ? 'access.untrustedLogin' : 'access.appLogin', current.login);
  }
  if (prior?.active === true && current.active === false) add('access.sessionEnd', current.seenAt);
  if (prior?.trusted === true && current.trusted === false) add('access.untrustDevice', current.seenAt);
  if (prior?.trusted === false && current.trusted === true) add('access.approveDevice', current.seenAt);
  return events;
}

export const sessionHealth: { state: 'starting' | 'live' | 'unavailable' } = { state: 'starting' };

// Reuse the worker's user snapshot for labels. Never attribute a home owner's identity to a shared device command.
export function createSessionJournal(db: Firestore, record: (event: ActivityEvent) => Promise<void>, key: string) {
  const profiles = new Map<string, string>();
  const previous = new Map<string, Observation>();
  let unsubscribe: (() => void) | undefined;
  let retry: NodeJS.Timeout | undefined;
  let stopped = false;
  let generation = 0;
  function failed() {
    if (stopped || retry) return;
    sessionHealth.state = 'unavailable';
    console.warn('[SESSIONS] Không đồng bộ được nhật ký phiên ứng dụng. Sẽ kết nối lại.');
    unsubscribe?.();
    unsubscribe = undefined;
    retry = setTimeout(() => { retry = undefined; start(); }, 60_000);
    retry.unref();
  }
  function start() {
    if (stopped || unsubscribe || retry) return;
    if (!key) { sessionHealth.state = 'unavailable'; return; }
    const epoch = ++generation;
    try {
      unsubscribe = db.collectionGroup('sessions').onSnapshot(snapshot => {
        if (epoch !== generation || stopped) return;
        sessionHealth.state = 'live';
        const events: ActivityEvent[] = [];
        const now = Date.now();
        for (const change of snapshot.docChanges()) {
          const doc = change.doc;
          const path = doc.ref.path;
          const parts = path.split('/');
          if (parts.length !== 4 || parts[0] !== 'users' || parts[2] !== 'sessions') continue;
          if (change.type === 'removed') { previous.delete(path); continue; }
          const name = profiles.get(parts[1]);
          if (!name) continue;
          const current = {
            path, seenAt: millis(doc.updateTime), login: millis(doc.get('lastLogin')),
            active: bool(doc.get('isActive')), trusted: bool(doc.get('isTrusted')),
            deviceName: doc.get('deviceName'), os: doc.get('os'),
          };
          events.push(...sessionEvents(current, previous.get(path), name, key, now));
          previous.set(path, { login: current.login, active: current.active, trusted: current.trusted });
        }
        // Limit concurrent writes during startup and preserve the newest entries if the store is full.
        void (async () => {
          for (const event of events.sort((a, b) => a.recordedAt - b.recordedAt)) {
            if (stopped || epoch !== generation) break;
            await record(event);
          }
        })().catch(failed);
      }, failed);
    } catch { failed(); }
  }
  return {
    profiles(snapshot: FirebaseFirestore.QuerySnapshot) {
      for (const change of snapshot.docChanges()) {
        const doc = change.doc;
        if (change.type === 'removed' || doc.get('isSubHome') === true) {
          profiles.delete(doc.id);
          continue;
        }
        profiles.set(doc.id, displayLabel(doc.get('displayName')) || displayLabel(doc.id) || 'Thành viên');
      }
      start();
    },
    close() {
      stopped = true;
      generation++;
      if (retry) clearTimeout(retry);
      unsubscribe?.();
      profiles.clear();
      previous.clear();
      sessionHealth.state = 'unavailable';
    },
  };
}
