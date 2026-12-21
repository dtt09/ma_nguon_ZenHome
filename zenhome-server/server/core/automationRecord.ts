import type { Request } from 'express';
import type { UserLookupResult } from '../utils/firestoreHelper';
import { allowsHomeTopic } from './accessPolicy';

const fields = {
  scenes: ['name', 'actions', 'iconName', 'colorValue', 'order'],
  schedules: ['topics', 'timeOn', 'timeOff', 'days', 'isActive'],
  timers: ['topic', 'action', 'minutes', 'timeStr', 'status', 'targetTime'],
};
export type AutomationSection = keyof typeof fields;
export function isAutomationSection(value: unknown): value is AutomationSection {
  return typeof value === 'string' && Object.prototype.hasOwnProperty.call(fields, value);
}

export function validRecordPatch(section: AutomationSection, patch: unknown): patch is Record<string, unknown> {
  if (!patch || typeof patch !== 'object' || Array.isArray(patch)) return false;
  const allowed = ['id', 'isShared', 'authorUid', 'authorName', ...fields[section]];
  return Object.keys(patch).every(k => allowed.includes(k));
}

export function recordInScope(req: Pick<Request, 'user'>, home: UserLookupResult, section: AutomationSection, data: Record<string, unknown>) {
  let topics: unknown[];
  if (section === 'scenes') {
    const actions = data.actions;
    if (!actions || typeof actions !== 'object' || Array.isArray(actions) ||
        !Object.values(actions).every(value => value === '0' || value === '1')) return false;
    topics = Object.keys(actions);
  } else if (section === 'schedules') {
    if (!Array.isArray(data.topics)) return false;
    topics = data.topics;
  } else {
    topics = [data.topic];
  }
  return topics.length > 0 && topics.every(topic => allowsHomeTopic(req, home, topic));
}

export function validRecordValues(section: AutomationSection, data: Record<string, unknown>) {
  const text = (value: unknown) => typeof value === 'string';
  const time = (value: unknown) => typeof value === 'string' && /^([01]\d|2[0-3]):[0-5]\d$/.test(value);
  if (data.isShared !== true || !text(data.authorUid) || !text(data.authorName)) return false;
  switch (section) {
    case 'scenes':
      return text(data.name) && text(data.iconName) && Number.isSafeInteger(data.colorValue) && Number.isSafeInteger(data.order);
    case 'schedules':
      return time(data.timeOn) && time(data.timeOff) && typeof data.isActive === 'boolean' &&
        Array.isArray(data.days) && data.days.length === 7 && data.days.every(day => typeof day === 'boolean');
    case 'timers':
      return text(data.action) && time(data.timeStr) && Number.isSafeInteger(data.targetTime) &&
        Number.isSafeInteger(data.minutes) && Number(data.minutes) > 0 &&
        ['active', 'completed', 'canceled'].includes(String(data.status));
  }
}
