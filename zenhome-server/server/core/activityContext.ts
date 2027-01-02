export const actorRoles = ['admin', 'member', 'system', 'unknown'] as const;
export const actorMethods = ['firebase', 'account', 'passkey', 'shared', 'declared', 'session', 'project', 'git', 'runtime', 'unknown'] as const;
export type ActivityRole = typeof actorRoles[number];
export type ActorMethod = typeof actorMethods[number];
export type ActivityActor = {
  role: ActivityRole;
  name: string;
  machine: string;
  method: ActorMethod;
  target?: string;
};

type Principal = {
  role: 'user' | 'admin';
  displayName?: string;
  authMethod?: ActorMethod;
  passkeyName?: string;
  adminMachine?: string;
};

// Keep short display labels only. Do not persist credentials, contact details, raw user agents or device IDs.
export function displayLabel(value: unknown): string {
  if (typeof value !== 'string' || value.length > 160) return '';
  const label = value.normalize('NFC').replace(/[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u202a-\u202e\u2066-\u2069]/g, ' ')
    .replace(/\s+/g, ' ').trim();
  if (!label || /[@<>{}\/\\=]|(?:\d[\s().-]*){9}|(?:[a-z0-9_-]{24,})|(?:\d{1,3}\.){3}\d{1,3}|\b(?:bearer|token|password|secret|api[_-]?key)\b/i.test(label)) return '';
  return Array.from(label).slice(0, 64).join('').trim();
}

export function foldSearch(value: string) {
  return value.normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().replace(/đ/g, 'd').replace(/\s+/g, ' ').trim();
}

// Only coarse, allowlisted families are derived from a client-supplied header.
export function clientMachine(userAgent?: string) {
  const ua = (userAgent || '').slice(0, 768);
  const os = /Android/i.test(ua) ? 'Android' : /iPad/i.test(ua) ? 'iPadOS' :
    /iPhone|iPod/i.test(ua) ? 'iOS' : /Windows/i.test(ua) ? 'Windows' : /CrOS/i.test(ua) ? 'ChromeOS' :
    /Macintosh|Mac OS X/i.test(ua) ? 'macOS' : /Linux/i.test(ua) ? 'Linux' : '';
  const app = /Edg(?:A|iOS|e)?\//i.test(ua) ? 'Edge' : /OPR\//i.test(ua) ? 'Opera' :
    /SamsungBrowser\//i.test(ua) ? 'Samsung Internet' : /Firefox\/|FxiOS\//i.test(ua) ? 'Firefox' :
    /Chrome\/|CriOS\//i.test(ua) ? 'Chrome' : /Safari\//i.test(ua) ? 'Safari' :
    /Dart\/|Flutter/i.test(ua) ? 'Ứng dụng ZenHome' : /^(node|undici)\b/i.test(ua) ? 'Node.js' : '';
  return [os, app].filter(Boolean).join(' · ') || 'Không rõ máy';
}

// Model labels are reported by the mobile client. They never select an identity or grant access.
export function reportedModel(value?: string) {
  if (!value || !/^(Android|iOS) [A-Za-z0-9][A-Za-z0-9 ,._()+-]{0,43}$/.test(value)) return '';
  const model = displayLabel(value);
  return model ? model + ' · ứng dụng báo' : '';
}

export function describeActor(user: Principal | undefined, ua?: string, target?: unknown, model?: string): ActivityActor {
  const role = user?.role === 'admin' ? 'admin' : user?.role === 'user' ? 'member' : 'unknown';
  const method = user?.authMethod ?? (role === 'unknown' ? 'unknown' : role === 'admin' ? 'shared' : 'firebase');
  const name = displayLabel(user?.displayName) || (role === 'unknown' ? 'Chưa xác thực' :
    role === 'member' ? 'Thành viên' : method === 'shared' ? 'Quản trị dùng mã chung' : 'Quản trị viên');
  const passkey = method === 'passkey' ? displayLabel(user?.passkeyName) : '';
  const reported = method === 'firebase' ? reportedModel(model) : '';
  const machine = (method === 'account' && displayLabel(user?.adminMachine)) || reported || [passkey, clientMachine(ua)].filter(Boolean).join(' · ');
  return { role, name, machine, method, target: displayLabel(target) };
}
