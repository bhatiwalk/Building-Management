import fs from 'node:fs';
import { initializeApp, cert, getApps } from 'firebase-admin/app';
import { getMessaging } from 'firebase-admin/messaging';
import { config } from '../../config.js';
import * as deviceTokens from '../../models/deviceToken.model.js';

let initialized = false;
let available = false;
let app = null;

const debugPush = process.env.PUSH_DEBUG === '1';

/** Start Firebase Admin once, only when the service account exists. */
function ensureFirebase() {
  if (initialized) return available;
  initialized = true;
  try {
    if (!fs.existsSync(config.firebaseServiceAccount)) return false;
    const serviceAccount = JSON.parse(fs.readFileSync(config.firebaseServiceAccount, 'utf8'));
    app = getApps()[0] ?? initializeApp({ credential: cert(serviceAccount) });
    available = true;
    return true;
  } catch (error) {
    console.warn('Push notifications disabled:', error?.message);
    return false;
  }
}

/**
 * Send a push to every device token of one user. Fire-and-forget:
 * the in-app notification row is already saved by the caller, so a
 * push failure (or no Firebase setup yet) never breaks the request.
 */
export async function sendPushToUser(userId, { title, body, data = {} }) {
  try {
    if (!ensureFirebase()) return;
    const rows = deviceTokens.listByUser(userId);
    if (!rows.length) return;
    const response = await getMessaging(app).sendEachForMulticast({
      tokens: rows.map((row) => row.token),
      notification: { title, body: body ?? '' },
      data: Object.fromEntries(
        Object.entries(data).map(([key, value]) => [key, String(value ?? '')]),
      ),
      android: { priority: 'high', notification: { channelId: 'sadguru_notifications' } },
    });
    response.responses.forEach((result, index) => {
      const code = result.error?.code ?? '';
      if (result.success) return;
      if (code.includes('unregistered') || code.includes('invalid-argument')) {
        deviceTokens.removeToken(rows[index].token);
      }
      if (debugPush) {
        console.warn('Push failed:', code, result.error?.message ?? '');
      }
    });
    if (debugPush) {
      console.log(
        `Push "${title}" -> ${response.successCount}/${rows.length} device(s) delivered`,
      );
    }
  } catch (error) {
    console.warn('Push send failed:', error?.message);
  }
}
