import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM expenses WHERE id = ?', [id]);

export const listAll = () =>
  all('SELECT * FROM expenses ORDER BY expense_date DESC, created_at DESC LIMIT 300');

export const totalAmount = () =>
  one('SELECT SUM(amount) AS total FROM expenses')?.total ?? 0;

export function insertExpense(row) {
  return run(
    `INSERT INTO expenses (id, expense_date, category, description, amount, has_bill, notes)
     VALUES (?, ?, ?, ?, ?, ?, ?)`,
    [row.id, row.expenseDate, row.category, row.description ?? null,
      row.amount ?? 0, row.hasBill ? 1 : 0, row.notes ?? null],
  );
}

const COLUMNS = {
  expenseDate: 'expense_date', category: 'category', description: 'description',
  amount: 'amount', hasBill: 'has_bill', notes: 'notes',
};

export function updateExpense(id, patch) {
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
  return run(`UPDATE expenses SET ${sets.join(', ')} WHERE id = ?`, values);
}

export const removeExpense = (id) => run('DELETE FROM expenses WHERE id = ?', [id]);
