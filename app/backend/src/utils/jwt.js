import crypto from 'node:crypto';

const b64url = (value) => Buffer.from(value).toString('base64url');

function signature(head, data, secret) {
  return crypto.createHmac('sha256', secret).update(`${head}.${data}`).digest('base64url');
}

export function signToken(payload, secret, ttlSeconds) {
  const now = Math.floor(Date.now() / 1000);
  const head = b64url(JSON.stringify({ alg: 'HS256', typ: 'JWT' }));
  const data = b64url(JSON.stringify({ ...payload, iat: now, exp: now + ttlSeconds }));
  return `${head}.${data}.${signature(head, data, secret)}`;
}

export function verifyToken(token, secret) {
  const parts = String(token || '').split('.');
  if (parts.length !== 3) return null;
  const [head, data, sig] = parts;
  const expected = signature(head, data, secret);
  const given = Buffer.from(sig);
  const want = Buffer.from(expected);
  if (given.length !== want.length || !crypto.timingSafeEqual(given, want)) return null;

  let payload;
  try {
    payload = JSON.parse(Buffer.from(data, 'base64url').toString('utf8'));
  } catch {
    return null;
  }
  if (!payload.exp || payload.exp < Math.floor(Date.now() / 1000)) return null;
  return payload;
}
