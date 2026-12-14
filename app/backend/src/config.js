import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const backendRoot = path.join(here, '..');

/** PORT=0 or a bad value falls back to 4000. */
function portFromEnv(value, fallback) {
  const port = Number(value);
  return Number.isInteger(port) && port > 0 ? port : fallback;
}

export const config = {
  port: portFromEnv(process.env.PORT, 4000),
  // 0.0.0.0 so the member app on a real phone (same Wi-Fi) can reach the
  // server at this computer's LAN address. Use HOST=127.0.0.1 to lock it.
  host: process.env.HOST || '0.0.0.0',
  jwtSecret: process.env.JWT_SECRET || 'dev-secret-change-before-deploy',
  tokenTtlSeconds: Number(process.env.TOKEN_TTL_SECONDS || 60 * 60 * 12),
  dbPath: process.env.DB_PATH || path.join(backendRoot, 'data', 'sadguru.db'),
  schemaPath: path.join(here, 'db', 'schema.sql'),
  appDir: path.join(backendRoot, '..', 'app'),
  adminDir: path.join(backendRoot, 'admin'),
  uploadsDir: path.join(backendRoot, 'data', 'uploads'),
  supportPhone: process.env.SUPPORT_PHONE || '7888162473',
  // Optional Firebase service account (push notifications). When the
  // file is missing, push sending is skipped and in-app notifications
  // keep working exactly as before.
  firebaseServiceAccount:
    process.env.FIREBASE_SERVICE_ACCOUNT || path.join(backendRoot, 'firebase-service-account.json'),
};
