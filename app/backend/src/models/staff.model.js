import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM staff WHERE id = ?', [id]);

export const findByUserId = (userId) => one('SELECT * FROM staff WHERE user_id = ?', [userId]);

export const listAll = () =>
  all('SELECT * FROM staff ORDER BY is_active DESC, name COLLATE NOCASE');

export const countActive = () =>
  one('SELECT COUNT(*) AS total FROM staff WHERE is_active = 1').total;

export const countByRole = (role) =>
  one('SELECT COUNT(*) AS total FROM staff WHERE role = ? AND is_active = 1', [role]).total;

export function insertStaff(row) {
  return run(
    `INSERT INTO staff
       (id, name, role, phone, aadhar_number, monthly_salary, employment_type, join_date,
        address, notes, user_id, is_active)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [row.id, row.name, row.role, row.phone ?? null, row.aadharNumber ?? null,
      row.monthlySalary ?? 0, row.employmentType ?? 'FullTime', row.joinDate ?? null,
      row.address ?? null, row.notes ?? null, row.userId ?? null, row.isActive === false ? 0 : 1],
  );
}

const COLUMNS = {
  name: 'name',
  role: 'role',
  phone: 'phone',
  aadharNumber: 'aadhar_number',
  monthlySalary: 'monthly_salary',
  employmentType: 'employment_type',
  joinDate: 'join_date',
  address: 'address',
  notes: 'notes',
  userId: 'user_id',
  isActive: 'is_active',
};

export function updateStaff(id, patch) {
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
  return run(`UPDATE staff SET ${sets.join(', ')} WHERE id = ?`, values);
}

export const removeStaff = (id) => run('DELETE FROM staff WHERE id = ?', [id]);
