import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM leaving_requests WHERE id = ?', [id]);

export const findLatestByFlat = (flatNumber) =>
  one(
    `SELECT * FROM leaving_requests
     WHERE flat_number = ?
     ORDER BY created_at DESC, rowid DESC
     LIMIT 1`,
    [flatNumber],
  );

export const findPendingByFlat = (flatNumber) =>
  one(
    `SELECT * FROM leaving_requests
     WHERE flat_number = ? AND status = 'Pending'
     ORDER BY created_at DESC, rowid DESC
     LIMIT 1`,
    [flatNumber],
  );

export const listAll = () =>
  all('SELECT * FROM leaving_requests ORDER BY created_at DESC, rowid DESC');

export function insertLeaving(row) {
  return run(
    `INSERT INTO leaving_requests
       (id, flat_number, tenant_name, user_id, leaving_date, reason, phone, status)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      row.id, row.flatNumber, row.tenantName ?? null, row.userId ?? null,
      row.leavingDate, row.reason ?? null, row.phone ?? null, row.status ?? 'Pending',
    ],
  );
}

export function updateLeaving(id, patch) {
  const map = {
    leavingDate: 'leaving_date',
    reason: 'reason',
    phone: 'phone',
    status: 'status',
  };
  const sets = [];
  const values = [];
  for (const [key, column] of Object.entries(map)) {
    if (patch[key] !== undefined) {
      sets.push(`${column} = ?`);
      values.push(patch[key]);
    }
  }
  if (sets.length === 0) return null;
  values.push(id);
  return run(`UPDATE leaving_requests SET ${sets.join(', ')} WHERE id = ?`, values);
}
