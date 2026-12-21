export function temperatureSafetyStatus(sample: { temp: number; updatedAt: string } | null | undefined, online: boolean, now: number) {
  if (!sample) return 'WAITING_FOR_DATA';
  const age = now - Date.parse(sample.updatedAt);
  // Firmware normally publishes every five minutes; allow one missed reading.
  if (!online || !Number.isFinite(sample.temp) || !Number.isFinite(age) || age < 0 || age > 10 * 60_000) return 'STALE_DATA';
  return sample.temp >= 50 ? 'FIRE_ALERT_DANGER' : 'SAFE_NORMAL';
}
