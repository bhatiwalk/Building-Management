import { all, one, run } from '../db/index.js';

export const findById = (id) => one('SELECT * FROM parking_slots WHERE id = ?', [id]);

export const findBySlot = (slotNumber) =>
  one('SELECT * FROM parking_slots WHERE slot_number = ?', [String(slotNumber || '')]);

export const listAll = () => all('SELECT * FROM parking_slots ORDER BY slot_number');

export function insertParking(row) {
  return run(
    `INSERT INTO parking_slots
       (id, slot_number, location, vehicle_number, owner_name, flat_number, monthly_charge, allocated_date)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [row.id, row.slotNumber, row.location ?? null, row.vehicleNumber ?? null,
      row.ownerName ?? null, row.flatNumber ?? null, row.monthlyCharge ?? 0, row.allocatedDate ?? null],
  );
}

const COLUMNS = {
  slotNumber: 'slot_number', location: 'location', vehicleNumber: 'vehicle_number',
  ownerName: 'owner_name', flatNumber: 'flat_number', monthlyCharge: 'monthly_charge',
  allocatedDate: 'allocated_date',
};

export function updateParking(id, patch) {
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
  return run(`UPDATE parking_slots SET ${sets.join(', ')} WHERE id = ?`, values);
}

export const removeParking = (id) => run('DELETE FROM parking_slots WHERE id = ?', [id]);
