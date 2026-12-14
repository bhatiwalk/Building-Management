import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM complaints WHERE id = ?', [id]);

export const listByFlat = (flatNumber) =>
  all('SELECT * FROM complaints WHERE flat_number = ? ORDER BY created_at DESC', [flatNumber]);

export const listAll = () =>
  all('SELECT * FROM complaints ORDER BY created_at DESC');

export const countOpenByFlat = (flatNumber) =>
  one(
    `SELECT COUNT(*) AS total FROM complaints
      WHERE flat_number = ? AND status <> 'Closed'`,
    [flatNumber],
  ).total;

export const countByStatus = () =>
  one(`SELECT
         COUNT(*) AS total,
         SUM(CASE WHEN status = 'Open' THEN 1 ELSE 0 END) AS open,
         SUM(CASE WHEN status = 'In Progress' THEN 1 ELSE 0 END) AS inProgress,
         SUM(CASE WHEN status = 'Closed' THEN 1 ELSE 0 END) AS closed
       FROM complaints`);

export function insertComplaint(row) {
  return run(
    `INSERT INTO complaints
       (id, flat_number, tenant_name, category, priority, description, status, photo_url)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [row.id, row.flatNumber, row.tenantName ?? null, row.category, row.priority,
      row.description, row.status ?? 'Open', row.photoUrl ?? null],
  );
}

export const updateStatus = (id, status) =>
  run('UPDATE complaints SET status = ?, updated_at = datetime(\'now\') WHERE id = ?', [status, id]);

export const removeComplaint = (id) => run('DELETE FROM complaints WHERE id = ?', [id]);
