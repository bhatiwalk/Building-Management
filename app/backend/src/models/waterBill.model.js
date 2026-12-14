import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM water_bills WHERE id = ?', [id]);

export const listAll = () => all('SELECT * FROM water_bills ORDER BY month DESC LIMIT 200');

export function insertWaterBill(row) {
  return run(
    `INSERT INTO water_bills (id, month, units, amount, due_date, status)
     VALUES (?, ?, ?, ?, ?, ?)`,
    [row.id, row.month, row.units ?? 0, row.amount ?? 0, row.dueDate ?? null, row.status ?? 'Pending'],
  );
}

const COLUMNS = {
  month: 'month', units: 'units', amount: 'amount', dueDate: 'due_date', status: 'status',
};

export function updateWaterBill(id, patch) {
  const sets = [];
  const values = [];
  for (const [key, column] of Object.entries(COLUMNS)) {
    if (patch[key] !== undefined) {
      sets.push(`${column} = ?`);
      values.push(patch[key]);
    }
  }
  if (sets.length === 0) return null;
  values.push(id);
  return run(`UPDATE water_bills SET ${sets.join(', ')} WHERE id = ?`, values);
}

export const removeWaterBill = (id) => run('DELETE FROM water_bills WHERE id = ?', [id]);
