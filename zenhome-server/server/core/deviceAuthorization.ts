import type { Request } from 'express';
import { findUser, type UserLookupResult } from '../utils/firestoreHelper';
import { parseDeviceBaseTopic, normalizeMacAddress, canonicalBaseTopic, getRegisteredDevice, hasMemberDeviceAccess } from './accessPolicy';
export * from './accessPolicy';

export interface AuthorizedDevice {
  user: UserLookupResult;
  device: any;
  baseTopic: string;
  macAddress: string;
}

export async function resolveRegisteredDevice(baseTopic: unknown): Promise<AuthorizedDevice | null> {
  const parsed = parseDeviceBaseTopic(baseTopic);
  if (!parsed) return null;

  const user = await findUser(parsed.homeId);
  if (!user || user.id !== parsed.homeId || !user.data.uid) return null;

  const storedMac = normalizeMacAddress(user.data?.macAddress);
  if (!storedMac || storedMac !== parsed.macAddress) return null;

  const device = getRegisteredDevice(user, parsed.room, parsed.deviceId);
  if (!device) return null;

  return {
    user,
    device,
    baseTopic: canonicalBaseTopic(user.id, storedMac, device.room, device.id),
    macAddress: storedMac,
  };
}

export async function authorizeDeviceRequest(
  req: Pick<Request, 'user'>,
  baseTopic: unknown,
  stateValue: unknown,
): Promise<AuthorizedDevice | null> {
  if (stateValue !== '0' && stateValue !== '1' && stateValue !== false && stateValue !== true) return null;
  const resolved = await resolveRegisteredDevice(baseTopic);
  if (!resolved || !hasMemberDeviceAccess(req, resolved.user, resolved.device.id)) return null;
  return resolved;
}
