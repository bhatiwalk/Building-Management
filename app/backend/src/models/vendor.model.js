import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM vendors WHERE id = ?', [id]);

export const listAll = () => all('SELECT * FROM vendors ORDER BY name COLLATE NOCASE');

export function insertVendor(row) {
  return run(
    `INSERT INTO vendors
       (id, name, category, phone, contract_amount, contract_start, contract_end, description, is_active)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [row.id, row.name, row.category ?? null, row.phone ?? null, row.contractAmount ?? 0,
      row.contractStart ?? null, row.contractEnd ?? null, row.description ?? null,
      row.isActive === false ? 0 : 1],
  );
}

const COLUMNS = {
  name: 'name', category: 'category', phone: 'phone', contractAmount: 'contract_amount',
  contractStart: 'contract_start', contractEnd: 'contract_end',
  description: 'description', isActive: 'is_active',
};

export function updateVendor(id, patch) {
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
  return run(`UPDATE vendors SET ${sets.join(', ')} WHERE id = ?`, values);
}

export const removeVendor = (id) => run('DELETE FROM vendors WHERE id = ?', [id]);
