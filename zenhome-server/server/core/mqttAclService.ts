import crypto from 'crypto';
import { normalizeMacAddress } from './accessPolicy';

export interface HubMqttCredentials {
  username: string;
  password: string;
  homeId: string;
  macAddress: string;
  baseTopic: string;
  allowedPublishTopics: string[];
  allowedSubscribeTopics: string[];
  aclConfigText: string;
  createdAt: string;
}

/**
 * Khởi tạo thông tin xác thực MQTT độc lập (Per-Hub Credentials) và cấu hình ACL giới hạn quyền tối thiểu
 * @param mac Địa chỉ MAC phần cứng của ESP32 Hub
 * @param homeId Mã định danh ngôi nhà hoặc tài khoản sở hữu
 */
export function generateHubMqttCredentials(mac: string, homeId: string): HubMqttCredentials {
  if (!mac || !homeId) {
    throw new Error('Cần cung cấp đầy đủ mac và homeId để khởi tạo MQTT ACL.');
  }

  const cleanMac = normalizeMacAddress(mac);
  if (!cleanMac || !/^[A-Za-z0-9_@.-]{1,128}$/.test(homeId) || ['.', '..'].includes(homeId)) throw new Error('Invalid Hub identity');
  const cleanHome = homeId;
  const username = 'hub_' + cleanMac.toLowerCase();
  const password = crypto.randomBytes(32).toString('base64url');
  const baseTopic = cleanHome + '/' + cleanMac;
  const prefixes = [baseTopic, cleanHome + '/' + cleanMac.match(/../g)!.join(':')];
  const topics = (suffixes: string[]) => prefixes.flatMap(prefix => suffixes.map(suffix => prefix + '/' + suffix));
  const allowedPublishTopics = topics(['system/ota_progress', 'system/ota_result', 'system/anomaly', 'security/alert',
    '+/+/state', 'nhiet_do_trong_nha', 'esp_status', 'heartbeat', 'setup/handshake', 'setup/done', 'sync/report', 'system/event']);
  const allowedSubscribeTopics = topics(['+/+/cmd', 'setup/confirm', 'system/members', 'system/config', 'system/reset', 'system/ota_update']);
  const aclConfigText = ['user ' + username, ...allowedPublishTopics.map(t => 'topic write ' + t),
    ...allowedSubscribeTopics.map(t => 'topic read ' + t)].join('\n');

  return {
    username,
    password,
    homeId: cleanHome,
    macAddress: cleanMac,
    baseTopic,
    allowedPublishTopics,
    allowedSubscribeTopics,
    aclConfigText,
    createdAt: new Date().toISOString(),
  };
}

/**
 * Kiểm tra tính hợp lệ của quyền truy cập topic theo tài khoản Hub (Software-Level ACL Validator)
 * @param username Tên tài khoản Hub MQTT
 * @param topic Topic đang phát hoặc đăng ký
 * @param action 'pub' | 'sub'
 */
export function validateHubTopicAccess(username: string, topic: string, action: 'pub' | 'sub', policy?: HubMqttCredentials): boolean {
  if (!policy || username !== policy.username || !topic || topic.includes('#') || topic.includes('\0')) return false;
  const segments = topic.split('/');
  if (segments.some(part => part.includes('+') && (action !== 'sub' || part !== '+'))) return false;
  const allowed = action === 'pub' ? policy.allowedPublishTopics : action === 'sub' ? policy.allowedSubscribeTopics : [];
  return segments.every(Boolean) && allowed.some(pattern => {
    const parts = pattern.split('/');
    return segments.length === parts.length && parts.every((part, i) => part === '+' || part === segments[i]);
  });
}
