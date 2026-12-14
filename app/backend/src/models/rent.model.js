import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM rent_payments WHERE id = ?', [id]);

export const findPeriod = (flatNumber, period) =>
  one('SELECT * FROM rent_payments WHERE flat_number = ? AND period = ?', [flatNumber, period]);

export const listByFlat = (flatNumber) =>
  all('SELECT * FROM rent_payments WHERE flat_number = ? ORDER BY period DESC', [flatNumber]);

/** Oldest unpaid bill. The member pays this bill first. */
export const findUnpaidLatest = (flatNumber) =>
  one(
    `SELECT * FROM rent_payments
     WHERE flat_number = ? AND status <> 'Paid'
     ORDER BY period ASC LIMIT 1`,
    [flatNumber],
  );

export const listByFlatYear = (flatNumber, year) =>
  all(
    `SELECT * FROM rent_payments
      WHERE flat_number = ? AND period LIKE ?
      ORDER BY period DESC`,
    [flatNumber, `${year}-%`],
  );

export const listByPeriod = (period) =>
  all('SELECT * FROM rent_payments WHERE period = ? ORDER BY flat_number', [period]);

/** Payments the member submitted, waiting for the admin to approve. */
export const listAwaitingApproval = (period) => {
  const where = "submitted_at IS NOT NULL AND submitted_at <> '' AND status <> 'Paid'";
  return period
    ? all(`SELECT * FROM rent_payments WHERE ${where} AND period = ? ORDER BY submitted_at DESC`, [period])
    : all(`SELECT * FROM rent_payments WHERE ${where} ORDER BY submitted_at DESC`);
};

export const listByYear = (year) =>
  all(
    `SELECT * FROM rent_payments WHERE period LIKE ? ORDER BY period DESC, flat_number`,
    [`${year}-%`],
  );

export const sumByFlatYear = (flatNumber, year) =>
  one(
    `SELECT
       SUM(CASE WHEN status = 'Paid' THEN amount ELSE 0 END) AS paid,
       SUM(CASE WHEN status <> 'Paid' THEN amount ELSE 0 END) AS pending
     FROM rent_payments
     WHERE flat_number = ? AND period LIKE ?`,
    [flatNumber, `${year}-%`],
  );

export const sumByPeriod = (period) =>
  one(
    `SELECT
       COUNT(*) AS total,
       SUM(CASE WHEN status = 'Paid' THEN 1 ELSE 0 END) AS paidCount,
       SUM(CASE WHEN status = 'Paid' THEN amount ELSE 0 END) AS collected,
       SUM(CASE WHEN status <> 'Paid' THEN amount ELSE 0 END) AS pending
     FROM rent_payments WHERE period = ?`,
    [period],
  );

export const sumByYear = (year) =>
  one(
    `SELECT
       SUM(CASE WHEN status = 'Paid' THEN amount ELSE 0 END) AS collected,
       SUM(CASE WHEN status <> 'Paid' THEN amount ELSE 0 END) AS pending
     FROM rent_payments WHERE period LIKE ?`,
    [`${year}-%`],
  );

export const listPeriods = () =>
  all('SELECT DISTINCT period FROM rent_payments ORDER BY period DESC');

export function insertRent(row) {
  return run(
    `INSERT INTO rent_payments
       (id, flat_number, period, amount, status, method, paid_date, txn_id, receipt_no, notes)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      row.id, row.flatNumber, row.period, row.amount, row.status ?? 'Pending',
      row.method ?? null, row.paidDate ?? null, row.txnId ?? null, row.receiptNo ?? null, row.notes ?? null,
    ],
  );
}

export const insertRentIfMissing = (row) =>
  run(
    `INSERT OR IGNORE INTO rent_payments (id, flat_number, period, amount, status)
     VALUES (?, ?, ?, ?, ?)`,
    [row.id, row.flatNumber, row.period, row.amount, row.status ?? 'Pending'],
  );

export function updateRent(id, patch) {
  const map = {
    amount: 'amount',
    status: 'status',
    method: 'method',
    paidDate: 'paid_date',
    txnId: 'txn_id',
    receiptNo: 'receipt_no',
    screenshotUrl: 'screenshot_url',
    submittedAt: 'submitted_at',
    notes: 'notes',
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
  return run(`UPDATE rent_payments SET ${sets.join(', ')} WHERE id = ?`, values);
}

export const removeRent = (id) => run('DELETE FROM rent_payments WHERE id = ?', [id]);
