import { all, one, run } from '../db/index.js';

export const findByNumber = (flatNumber) =>
  one('SELECT * FROM flats WHERE flat_number = ?', [String(flatNumber || '')]);

export const findById = (id) => one('SELECT * FROM flats WHERE id = ?', [id]);

export const listAll = () => all('SELECT * FROM flats ORDER BY flat_number');

export const listVacant = () =>
  all("SELECT * FROM flats WHERE status <> 'Active' ORDER BY flat_number");

export const countByStatus = () =>
  one(`SELECT
         COUNT(*) AS total,
         SUM(CASE WHEN status = 'Active' THEN 1 ELSE 0 END) AS occupied,
         SUM(CASE WHEN status = 'Vacant' THEN 1 ELSE 0 END) AS vacant
       FROM flats`);

export function insertFlat(flat) {
  return run(
    `INSERT INTO flats
       (id, flat_number, flat_type, tenant_name, phone, aadhar_number, emergency_contact,
        monthly_rent, security_deposit, check_in_date, lease_end_date, members, status, notes,
        due_date, payment_qr_slot)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      flat.id, flat.flatNumber, flat.flatType ?? '2 BHK', flat.tenantName ?? null, flat.phone ?? null,
      flat.aadharNumber ?? null, flat.emergencyContact ?? null, flat.monthlyRent ?? 0,
      flat.securityDeposit ?? 0, flat.checkInDate ?? null, flat.leaseEndDate ?? null,
      flat.members ?? null, flat.status ?? 'Active', flat.notes ?? null, flat.dueDate ?? null,
      flat.paymentQrSlot ?? null,
    ],
  );
}

const COLUMNS = {
  flatNumber: 'flat_number',
  flatType: 'flat_type',
  tenantName: 'tenant_name',
  phone: 'phone',
  aadharNumber: 'aadhar_number',
  emergencyContact: 'emergency_contact',
  monthlyRent: 'monthly_rent',
  securityDeposit: 'security_deposit',
  checkInDate: 'check_in_date',
  leaseEndDate: 'lease_end_date',
  dueDate: 'due_date',
  paymentQrSlot: 'payment_qr_slot',
  members: 'members',
  status: 'status',
  notes: 'notes',
};

export function updateFlat(id, patch) {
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
  return run(`UPDATE flats SET ${sets.join(', ')} WHERE id = ?`, values);
}

export const removeFlat = (id) => run('DELETE FROM flats WHERE id = ?', [id]);
