import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM light_bills WHERE id = ?', [id]);

export const listAll = () =>
  all('SELECT * FROM light_bills ORDER BY created_at DESC, rowid DESC');

export const listByUser = (userId) =>
  all('SELECT * FROM light_bills WHERE uploaded_by = ? ORDER BY created_at DESC, rowid DESC', [userId]);

export function insertLightBill(row) {
  return run(
    `INSERT INTO light_bills (id, image_url, note, uploaded_by, staff_name, status)
     VALUES (?, ?, ?, ?, ?, 'Pending')`,
    [row.id, row.imageUrl, row.note ?? null, row.uploadedBy ?? null, row.staffName ?? null],
  );
}

export function setStatus(id, status) {
  return run(
    `UPDATE light_bills SET status = ?, updated_at = datetime('now') WHERE id = ?`,
    [status, id],
  );
}

export const removeLightBill = (id) => run('DELETE FROM light_bills WHERE id = ?', [id]);
