import { normalizeMacAddress } from './accessPolicy';

type HubHome = { uid?: unknown; macAddress?: unknown; hubBindingId?: unknown };
type Binding = { homeId?: unknown; ownerUid?: unknown; hubBindingId?: unknown };

export function matchesHubBinding(homeId: string, home: HubHome, mac: string, binding?: Binding): boolean {
  return !!binding && typeof home.uid === 'string' && !!home.uid &&
    binding.homeId === homeId && binding.ownerUid === home.uid && binding.hubBindingId === home.hubBindingId &&
    normalizeMacAddress(home.macAddress) === mac;
}

// A new enrollment gets its own readings, even if the same MAC returns to this home.
export function hubTelemetryKey(homeId: string, home: HubHome): string | null {
  const mac = normalizeMacAddress(home.macAddress);
  if (!mac || typeof home.uid !== 'string' || !home.uid) return null;
  return JSON.stringify([homeId, home.uid, mac, home.hubBindingId ?? null]);
}
