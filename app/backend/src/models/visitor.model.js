import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM visitors WHERE id = ?', [id]);

export const listAll = () =>
  all('SELECT * FROM visitors ORDER BY check_in DESC LIMIT 200');

export const listInside = () =>
  all('SELECT * FROM visitors WHERE check_out IS NULL ORDER BY check_in DESC');

export const countToday = () =>
  one("SELECT COUNT(*) AS total FROM visitors WHERE date(check_in) = date('now')").total;

export function insertVisitor(row) {
  return run(
    `INSERT INTO visitors (id, name, phone, vehicle_number, flat_number, purpose, staff_name, check_in)
     VALUES (?, ?, ?, ?, ?, ?, ?, COALESCE(?, datetime('now')))`,
    [row.id, row.name, row.phone ?? null, row.vehicleNumber ?? null, row.flatNumber ?? null,
      row.purpose ?? null, row.staffName ?? null, row.checkIn ?? null],
  );
}

export const checkout = (id) =>
  run("UPDATE visitors SET check_out = datetime('now') WHERE id = ? AND check_out IS NULL", [id]);

export const removeVisitor = (id) => run('DELETE FROM visitors WHERE id = ?', [id]);
