import { X509Certificate, createPrivateKey, generateKeyPairSync, randomBytes } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const caDirectory = fileURLToPath(new URL('../../../scripts/keys/ca/', import.meta.url));
const clientAuthOid = '1.3.6.1.5.5.7.3.2';

function current(cert: X509Certificate, now = Date.now()): boolean {
  return Date.parse(cert.validFrom) <= now && now < Date.parse(cert.validTo);
}

export function getOrCreateRootCa() {
  const caCertPem = process.env.ZENHOME_ROOT_CA_CERT || fs.readFileSync(path.join(caDirectory, 'zenhome_root_ca.pem'), 'utf8');
  const caKeyPem = process.env.ZENHOME_ROOT_CA_KEY || fs.readFileSync(path.join(caDirectory, 'zenhome_root_ca_private.pem'), 'utf8');
  const ca = new X509Certificate(caCertPem);
  if (!ca.ca || !current(ca) || !ca.checkPrivateKey(createPrivateKey(caKeyPem))) throw new Error('Invalid or expired signing CA');
  return { caCertPem, caKeyPem };
}

export function verifyHubClientCertificate(pem: string, caCertPem?: string): boolean {
  try {
    const ca = new X509Certificate(caCertPem || getOrCreateRootCa().caCertPem);
    const cert = new X509Certificate(pem);
    return ca.ca && current(ca) && current(cert) && !cert.ca && cert.checkIssued(ca)
      && cert.verify(ca.publicKey) && !!cert.keyUsage?.includes(clientAuthOid);
  } catch {
    return false;
  }
}

export function generateHubClientCert(mac: string, homeId: string, options: { keyType?: 'ec' | 'rsa'; validityDays?: number } = {}) {
  if (!/^[A-F0-9]{12}$/.test(mac) || !/^[A-Za-z0-9_@.-]{1,128}$/.test(homeId)) throw new Error('Invalid Hub identity');
  const days = options.validityDays ?? 365;
  if (!Number.isInteger(days) || days < 1 || days > 365) throw new Error('Invalid certificate lifetime');
  const { caCertPem, caKeyPem } = getOrCreateRootCa();
  const commonName = 'hub_' + mac.toLowerCase();
  const key = options.keyType === 'rsa' ? generateKeyPairSync('rsa', { modulusLength: 2048 }).privateKey
    : generateKeyPairSync('ec', { namedCurve: 'prime256v1' }).privateKey;
  const clientKeyPem = key.export({ format: 'pem', type: 'pkcs8' }).toString();
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'zenhome-cert-'));
  function openssl(args: string[]) {
    return execFileSync('openssl', args, { cwd: tmp, encoding: 'utf8', windowsHide: true, timeout: 10000, stdio: ['ignore', 'pipe', 'pipe'] });
  }
  try {
    for (const [name, value] of Object.entries({ 'hub.key': clientKeyPem, 'ca.key': caKeyPem, 'ca.pem': caCertPem,
      'client.ext': 'basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=clientAuth\n' })) {
      fs.writeFileSync(path.join(tmp, name), value, { mode: 0o600, flag: 'wx' });
    }
    openssl(['req', '-new', '-key', 'hub.key', '-subj', '/CN=' + commonName + '/OU=' + homeId, '-out', 'hub.csr']);
    const clientCertPem = openssl(['x509', '-req', '-in', 'hub.csr', '-CA', 'ca.pem', '-CAkey', 'ca.key',
      '-set_serial', '0x' + randomBytes(16).toString('hex'), '-days', String(days), '-sha256', '-extfile', 'client.ext']);
    const cert = new X509Certificate(clientCertPem);
    if (!verifyHubClientCertificate(clientCertPem, caCertPem) || !cert.checkPrivateKey(key)) throw new Error('Certificate validation failed');
    return { clientCertPem, clientKeyPem, caCertPem, macAddress: mac, homeId, commonName,
      fingerprintSha256: cert.fingerprint256, validFrom: cert.validFrom, validTo: cert.validTo };
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
}
