import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM notifications WHERE id = ?', [id]);

export const listByUser = (userId) =>
  all('SELECT * FROM notifications WHERE user_id = ? ORDER BY created_at DESC, rowid DESC', [userId]);

export const countUnread = (userId) => {
  const row = one('SELECT COUNT(*) AS n FROM notifications WHERE user_id = ? AND is_read = 0', [userId]);
  return row?.n ?? 0;
};

export function insertNotification(row) {
  return run(
    'INSERT INTO notifications (id, user_id, type, title, body) VALUES (?, ?, ?, ?, ?)',
    [row.id, row.userId, row.type, row.title, row.body ?? null],
  );
}

export function markRead(id, userId) {
  return run('UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?', [id, userId]);
}

export function markAllRead(userId) {
  return run('UPDATE notifications SET is_read = 1 WHERE user_id = ? AND is_read = 0', [userId]);
}
