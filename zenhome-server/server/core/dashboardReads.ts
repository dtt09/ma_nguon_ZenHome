import type { Request, Response } from 'express';
import { createDashboardCache } from './dashboardCache';

export type DashboardReadIssue = 'sessions' | 'crash_logs' | 'bug_reports' | 'app_version' | 'devices';

export function dashboardDevices(value: unknown, issues: Set<DashboardReadIssue>, defaultWatts: number | null) {
  if (value === undefined) return [];
  if (!Array.isArray(value)) {
    issues.add('devices');
    return [];
  }

  return value.flatMap((device, index) => {
    // Keep the original position for fallback identifiers and pins if earlier rows were invalid.
    if (!device || typeof device !== 'object' || Array.isArray(device) ||
        [device.name, device.type, device.room].some(v => v != null && typeof v !== 'string') ||
        (device.id != null && typeof device.id !== 'string' && !Number.isFinite(device.id)) ||
        (device.pin != null && !Number.isFinite(device.pin)) ||
        (device.powerWatts != null && !Number.isFinite(device.powerWatts)) ||
        (device.isOn != null && typeof device.isOn !== 'boolean')) {
      issues.add('devices');
      return [];
    }
    return [{
      id: device.id || `dev_${index}`,
      name: device.name || `Kênh ${index + 1}`,
      pin: device.pin ?? index,
      type: device.type || 'relay',
      isOn: device.isOn ?? false,
      room: device.room || 'Phòng chính',
      powerWatts: device.powerWatts ?? defaultWatts,
    }];
  });
}

export function createDashboardReader<T extends { readIssues: DashboardReadIssue[] }>(
  load: () => Promise<T>,
  emulatorHost = process.env.FIRESTORE_EMULATOR_HOST,
) {
  const source = emulatorHost ? 'emulator' : 'cloud';
  const cache = createDashboardCache(load, 4000, data => data.readIssues.length === 0);

  async function sync(req: Request, res: Response) {
    res.set('Cache-Control', 'no-store');
    const startTime = Date.now();
    const forced = req.query.force === 'true' || req.headers['cache-control'] === 'no-cache';
    try {
      const { data, cached } = await cache.read(forced);
      res.json({ ...data, source, cached, elapsedMs: Date.now() - startTime });
    } catch {
      res.status(503).json({ success: false, code: 'DATABASE_UNAVAILABLE', source });
    }
  }

  return { sync, invalidate: cache.invalidate };
}
