import { all, run } from '../db/index.js';

export const listByUser = (userId) =>
  all('SELECT * FROM device_tokens WHERE user_id = ?', [userId]);

export function upsertToken({ token, userId, platform }) {
  return run(
    `INSERT INTO device_tokens (token, user_id, platform)
     VALUES (?, ?, ?)
     ON CONFLICT(token) DO UPDATE SET user_id = excluded.user_id,
       platform = excluded.platform, updated_at = datetime('now')`,
    [token, userId, platform ?? null],
  );
}

export const removeToken = (token) => run('DELETE FROM device_tokens WHERE token = ?', [token]);
