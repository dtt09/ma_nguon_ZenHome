import type { Request } from 'express';
import type { UserLookupResult } from '../utils/firestoreHelper';

export function checkUserPermission(req: Pick<Request, 'user'>, targetUser: { id: string; data?: any }): boolean {
  if (checkOwnerOrAdminPermission(req, targetUser)) return true;
  const actor = req.user;
  if (!actor) return false;
  const ids = [actor.uid, actor.accountId].filter((v): v is string => Boolean(v));
  const contains = (values: unknown) => Array.isArray(values) && ids.some(id => values.includes(id));
  const name = actor.accountId;
  return !!name && !contains(targetUser.data?.disabledMembers) && !contains(targetUser.data?.disabledUids)
    && Array.isArray(targetUser.data?.sharedWith) && targetUser.data.sharedWith.includes(name)
    && targetUser.data?.memberUids?.[name] === actor.uid;
}

/**
 * Kiểm tra quyền Chủ nhà hoặc Quản trị viên (Owner / Super-Admin only)
 * Nghiêm cấm Thành viên phụ (Members) can thiệp vào các cài đặt phần cứng, cấu hình pin, reset, hoặc liên kết Hub
 */
export function checkOwnerOrAdminPermission(req: Pick<Request, 'user'>, targetUser: { id: string; data?: any }): boolean {
  if (req.user?.role === 'admin') return true;
  if (!req.user) return false;
  return !!req.user.uid && req.user.uid === targetUser.data?.uid;
}

export interface ParsedDeviceTopic {
  homeId: string;
  macAddress: string;
  room: string;
  deviceId: string;
}

const MAX_TOPIC_LENGTH = 256;
const MAX_SEGMENT_LENGTH = 96;
const SAFE_HOME = /^[A-Za-z0-9_@.-]+$/;
const SAFE_ROOM_OR_ID = /^[A-Za-z0-9_-]+$/;

export function normalizeMacAddress(value: unknown): string | null {
  if (typeof value !== 'string') return null;
  const clean = value.trim().replace(/[:-]/g, '').toUpperCase();
  if (/^[0-9A-F]{12}$/.test(clean) && /^(?:[0-9A-Fa-f]{12}|(?:[0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}|(?:[0-9A-Fa-f]{2}-){5}[0-9A-Fa-f]{2})$/.test(value)) return clean;
  return null;
}

export function parseDeviceBaseTopic(topic: unknown): ParsedDeviceTopic | null {
  if (typeof topic !== 'string' || topic.length === 0 || topic.length > MAX_TOPIC_LENGTH) return null;
  const parts = topic.split('/');
  if (parts.length !== 4 || parts.some((part) => !part || part.length > MAX_SEGMENT_LENGTH)) {
    return null;
  }

  const [homeId, rawMac, room, deviceId] = parts;
  const macAddress = normalizeMacAddress(rawMac);
  if (!SAFE_HOME.test(homeId) || !macAddress || !SAFE_ROOM_OR_ID.test(room) || !SAFE_ROOM_OR_ID.test(deviceId)) return null;
  return { homeId, macAddress, room, deviceId };
}

export function canonicalBaseTopic(homeId: string, macAddress: string, room: string, deviceId: string): string {
  return `${homeId}/${macAddress}/${room}/${deviceId}`;
}

export function getRegisteredDevice(user: UserLookupResult, room: string, deviceId: string): any | null {
  const devices: any[] = Array.isArray(user.data?.devices) ? user.data.devices : [];
  return devices.find((device) => device && device.id === deviceId && device.room === room) || null;
}

export function hasMemberDeviceAccess(req: Pick<Request, 'user'>, user: UserLookupResult, deviceId: string): boolean {
  if (checkOwnerOrAdminPermission(req, user)) return true;
  if (!req.user || !checkUserPermission(req, user)) return false;
  const keys = [req.user.uid, req.user.accountId].filter((key): key is string => Boolean(key));
  const grants = user.data?.memberDevicePermissions ?? {};
  if (typeof grants !== 'object' || Array.isArray(grants)) return false;
  // Mobile omits the entry when all devices are shared with an active member.
  return keys.every(key => !Object.prototype.hasOwnProperty.call(grants, key) ||
    (Array.isArray(grants[key]) && (grants[key].includes('*') || grants[key].includes(deviceId))));
}

export function allowsHomeTopic(req: Pick<Request, 'user'>, user: UserLookupResult, topic: unknown): boolean {
  const parsed = parseDeviceBaseTopic(topic);
  return !!parsed && parsed.homeId === user.id && parsed.macAddress === normalizeMacAddress(user.data?.macAddress)
    && !!getRegisteredDevice(user, parsed.room, parsed.deviceId) && hasMemberDeviceAccess(req, user, parsed.deviceId);
}

export function canEditAutomation(req: Pick<Request, 'user'>, user: UserLookupResult): boolean {
  if (checkOwnerOrAdminPermission(req, user)) return true;
  if (!req.user || !checkUserPermission(req, user)) return false;
  const name = req.user.accountId!;
  const editors = user.data?.automationEditors;
  return (Array.isArray(editors) && editors.includes(name)) || user.data?.memberRoles?.[name] === 'co_owner';
}

export function canonicalTopicForUserDevice(user: UserLookupResult, device: any): string | null {
  const macAddress = normalizeMacAddress(user.data?.macAddress);
  if (!macAddress || !device || typeof device.id !== 'string' || typeof device.room !== 'string') return null;
  if (!SAFE_HOME.test(user.id) || !SAFE_ROOM_OR_ID.test(device.id) || !SAFE_ROOM_OR_ID.test(device.room)) return null;
  return canonicalBaseTopic(user.id, macAddress, device.room, device.id);
}
