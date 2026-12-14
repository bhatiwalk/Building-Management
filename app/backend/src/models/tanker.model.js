import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM water_tankers WHERE id = ?', [id]);

export const listAll = () =>
  all('SELECT * FROM water_tankers ORDER BY entry_date DESC LIMIT 200');

export const countMonth = () =>
  one(
    `SELECT COUNT(*) AS total, SUM(amount) AS amount
       FROM water_tankers WHERE strftime('%Y-%m', entry_date) = strftime('%Y-%m', 'now')`,
  );

export function insertTanker(row) {
  return run(
    `INSERT INTO water_tankers
       (id, entry_date, tanker_size, supplier_name, driver_name, amount, payment_status, created_by)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [row.id, row.entryDate, row.tankerSize ?? 0, row.supplierName ?? null, row.driverName ?? null,
      row.amount ?? 0, row.paymentStatus ?? 'Pending', row.createdBy ?? null],
  );
}

export const removeTanker = (id) => run('DELETE FROM water_tankers WHERE id = ?', [id]);
