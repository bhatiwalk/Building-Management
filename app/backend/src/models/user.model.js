import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM users WHERE id = ?', [id]);

export const findByEmail = (email) =>
  one('SELECT * FROM users WHERE lower(email) = lower(?)', [String(email || '').trim()]);

export const countUsers = () => one('SELECT COUNT(*) AS total FROM users').total;

export const countByRole = (role) =>
  one('SELECT COUNT(*) AS total FROM users WHERE role = ?', [role]).total;

export const listByRole = (role) =>
  all('SELECT * FROM users WHERE role = ? ORDER BY full_name COLLATE NOCASE', [role]);

export const listAll = () =>
  all("SELECT * FROM users ORDER BY role, full_name COLLATE NOCASE");

export const listPending = () =>
  all("SELECT * FROM users WHERE status = 'Pending' ORDER BY created_at DESC");

export const emailTaken = (email, exceptId = null) => {
  const row = one('SELECT id FROM users WHERE lower(email) = lower(?)', [String(email || '').trim()]);
  return Boolean(row) && row.id !== exceptId;
};

const COLUMNS = {
  fullName: 'full_name',
  email: 'email',
  phone: 'phone',
  role: 'role',
  flatNumber: 'flat_number',
  staffRole: 'staff_role',
  address: 'address',
  aadharNumber: 'aadhar_number',
  joinDate: 'join_date',
  emergencyContact: 'emergency_contact',
  members: 'members',
  notes: 'notes',
  status: 'status',
  passwordHash: 'password_hash',
  isActive: 'is_active',
};

export function insertUser({
  id, fullName, email, phone, role, flatNumber, staffRole, address, aadharNumber,
  joinDate, emergencyContact, members, notes, status = 'Active', passwordHash, isActive,
}) {
  const active = isActive ?? status === 'Active';
  return run(
    `INSERT INTO users
       (id, full_name, email, phone, role, flat_number, staff_role, address, aadhar_number,
        join_date, emergency_contact, members, notes, status, password_hash, is_active)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [id, fullName, String(email).trim().toLowerCase(), phone ?? null, role, flatNumber ?? null,
      staffRole ?? null, address ?? null, aadharNumber ?? null, joinDate ?? null,
      emergencyContact ?? null, members ?? null, notes ?? null, status, passwordHash,
      active ? 1 : 0],
  );
}

export function updateUser(id, patch) {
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
  return run(`UPDATE users SET ${sets.join(', ')} WHERE id = ?`, values);
}

export function setStatus(id, status) {
  return run('UPDATE users SET status = ?, is_active = ? WHERE id = ?', [
    status,
    status === 'Active' ? 1 : 0,
    id,
  ]);
}

export const removeUser = (id) => run('DELETE FROM users WHERE id = ?', [id]);
