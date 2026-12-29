import { all, one, run } from './index.js';
import { newId, currentPeriod } from '../utils/id.js';
import { hashPassword } from '../utils/password.js';
import { countUsers, insertUser } from '../models/user.model.js';
import { insertFlat } from '../models/flat.model.js';
import { insertRent } from '../models/rent.model.js';
import { insertComplaint } from '../models/complaint.model.js';
import { insertNotice } from '../models/notice.model.js';
import { insertStaff } from '../models/staff.model.js';

/**
 * Demo flat-member check-in date.
 *
 * The rent countdown uses this date. One month starts on this date.
 * The demo rent bill always uses the current month (December 2026
 * now). The November 2026 bill is removed.
 */
const DEMO_CHECK_IN = '2026-11-10';
const DEMO_LEASE_END = '2027-11-10';
const DEMO_QR_URL = '/uploads/qr/demo-rent-qr.png';

// Same flats and rents as the live admin panel.
const FLATS = [
  ['101', '2 BHK', 'Company', 15000, 20000],
  ['102', '2 BHK', 'Shubham', 15000, 20000],
  ['103', '2 BHK', 'Sagar Jawale', 15000, 30000],
  ['201', '2 BHK', 'Praful Shewate', 13000, 20000],
  ['202', '2 BHK', 'Sisugoswami', 15000, 20000],
  ['203', '2 BHK', 'Sweta Raj', 12000, 20000],
  ['301', '2 BHK', 'Indra Phand', 15000, 20000],
  ['302', '2 BHK', 'Aniket Narawade', 15000, 20000],
  ['303', '2 BHK', 'Faraz Shaikh', 14000, 20000],
  ['401', '2 BHK', 'Prerna Lohar', 15000, 20000],
  ['402', '2 BHK', 'Kulkarni 4-Boys', 11500, 20000],
  ['403', '2 BHK', 'Kulkarni 4-Boys', 11500, 20000],
  ['501', '1 BHK', null, 15000, 20000],
  ['502', '2 BHK', 'Dodamani', 12000, 20000],
  ['503', '2 BHK', 'Satyam', 14000, 20000],
  ['601', '2 BHK', 'Bhatliwal', 17000, 20000],
];

const USERS = [
  {
    fullName: 'Sadguru Admin',
    email: 'admin@sadguru.local',
    phone: '7888162473',
    role: 'admin',
    address: 'Sadguru Residency, Pune',
    password: 'Admin@123',
  },
  {
    fullName: 'Sunil Deshmukh',
    email: 'owner@sadguru.local',
    phone: '7888162473',
    role: 'owner',
    address: 'Flat 601, Sadguru Residency',
    aadharNumber: '4123 5566 7788',
    password: 'Owner@123',
  },
  {
    fullName: 'Ramesh Pawar',
    email: 'caretaker@sadguru.local',
    phone: '9822011223',
    role: 'caretaker',
    staffRole: 'Watchman',
    joinDate: '2024-04-01',
    address: 'Room 1, Sadguru Residency',
    aadharNumber: '5511 2233 4455',
    password: 'Care@123',
  },
  {
    fullName: 'Faraz Shaikh',
    email: 'faraz@sadguru.local',
    phone: '9668575986',
    role: 'tenant',
    flatNumber: '303',
    emergencyContact: '9668575900',
    members: '3',
    password: 'Tenant@123',
  },
];

const STAFF = [
  {
    name: 'Ramesh Pawar',
    role: 'Watchman',
    phone: '9822011223',
    aadharNumber: '5511 2233 4455',
    monthlySalary: 15000,
    employmentType: 'FullTime',
    joinDate: '2024-04-01',
    address: 'Room 1, Sadguru Residency',
    email: 'caretaker@sadguru.local',
  },
  {
    name: 'Sunita More',
    role: 'Cleaner',
    phone: '9765443322',
    monthlySalary: 9000,
    employmentType: 'PartTime',
    joinDate: '2025-01-15',
    address: 'Kothrud, Pune',
  },
];

export function seed({ force = false } = {}) {
  if (force) {
    for (const table of ['users', 'flats', 'rent_payments', 'complaints', 'notices', 'staff', 'visitors', 'water_tankers']) {
      run(`DELETE FROM ${table}`);
    }
  }

  if (countUsers() > 0) return { seeded: false };

  for (const [flatNumber, flatType, tenantName, rent, deposit] of FLATS) {
    insertFlat({
      id: newId(),
      flatNumber,
      flatType,
      tenantName,
      monthlyRent: rent,
      securityDeposit: deposit,
      checkInDate: tenantName ? DEMO_CHECK_IN : null,
      leaseEndDate: tenantName ? DEMO_LEASE_END : null,
      members: tenantName ? '3' : null,
      status: tenantName ? 'Active' : 'Vacant',
      paymentQrSlot: '1',
    });
  }

  const userIds = new Map();
  for (const user of USERS) {
    const id = newId();
    insertUser({
      id,
      fullName: user.fullName,
      email: user.email,
      phone: user.phone,
      role: user.role,
      flatNumber: user.flatNumber,
      staffRole: user.staffRole,
      address: user.address,
      aadharNumber: user.aadharNumber,
      joinDate: user.joinDate,
      emergencyContact: user.emergencyContact,
      members: user.members,
      status: 'Active',
      passwordHash: hashPassword(user.password),
    });
    userIds.set(user.email, id);
  }

  for (const member of STAFF) {
    insertStaff({
      id: newId(),
      name: member.name,
      role: member.role,
      phone: member.phone,
      aadharNumber: member.aadharNumber,
      monthlySalary: member.monthlySalary,
      employmentType: member.employmentType,
      joinDate: member.joinDate,
      address: member.address,
      userId: member.email ? userIds.get(member.email) : null,
    });
  }

  // This month: every flat is pending, like the live panel.
  // Flat 303 (demo member) also uses this month now.
  const period = currentPeriod();
  const demoPeriod = period;
  for (const [flatNumber, , , rent] of FLATS) {
    insertRent({
      id: newId(),
      flatNumber,
      period: flatNumber === '303' ? demoPeriod : period,
      amount: rent,
      status: 'Pending',
    });
  }

  insertNotice({
    id: newId(),
    title: 'Water tanker on 14 Dec, 8 am',
    content: 'Store water for the day. Municipal supply is off after 9 am.',
    isPinned: true,
  });
  insertNotice({
    id: newId(),
    title: 'Lift service on 12 Dec, 10 am',
    content: 'The lift stays closed for 2 hours.',
  });
  insertNotice({
    id: newId(),
    title: 'Pay rent before 5th',
    content: 'Late payment adds ₹200 per week.',
  });

  insertComplaint({
    id: newId(),
    flatNumber: '303',
    tenantName: 'Faraz Shaikh',
    category: 'Lift',
    priority: 'High',
    description: 'Lift stops on 2nd floor since morning.',
  });

  return { seeded: true, flats: FLATS.length, users: USERS.length, staff: STAFF.length };
}

/** Makes sure the panel can always be opened, also on an old database. */
export function ensureAdmin() {
  const total = one("SELECT COUNT(*) AS total FROM users WHERE role = 'admin'").total;
  if (total > 0) return false;

  insertUser({
    id: newId(),
    fullName: 'Sadguru Admin',
    email: 'admin@sadguru.local',
    phone: '7888162473',
    role: 'admin',
    address: 'Sadguru Residency, Pune',
    status: 'Active',
    passwordHash: hashPassword('Admin@123'),
  });
  return true;
}

/**
 * Sets the demo check-in date on an old database.
 *
 * Runs on every start. It only changes the demo flat (303) and only
 * when its date is missing or is the old demo date. It never changes
 * a date the admin set by hand.
 *
 * It puts the demo rent bill on the current month. So the member
 * sees the December 2026 bill now. The November 2026 bill is removed.
 */
function ensureDemoFlat() {
  const demo = one("SELECT * FROM flats WHERE flat_number = '303'");
  if (!demo) return false;

  let changed = false;
  const oldDates = [null, '', '2026-11-01', '2026-11-07'];
  if (oldDates.includes(demo.check_in_date) && demo.check_in_date !== DEMO_CHECK_IN) {
    run("UPDATE flats SET check_in_date = ?, lease_end_date = ? WHERE flat_number = '303'",
      [DEMO_CHECK_IN, DEMO_LEASE_END]);
    changed = true;
  }

  const period = currentPeriod();
  const bill = one(
    'SELECT id, period, status FROM rent_payments WHERE flat_number = ? AND period = ?',
    ['303', period],
  );
  if (!bill) {
    insertRent({
      id: newId(),
      flatNumber: '303',
      period,
      amount: demo.monthly_rent,
      status: 'Pending',
    });
    changed = true;
  }

  // The member sees only the current month bill (December 2026 now).
  // So the demo flat keeps no November 2026 bill and no bill
  // before the check-in month.
  const removed = run(
    "DELETE FROM rent_payments WHERE flat_number = '303' AND period <> ?",
    [period],
  );
  if (removed?.changes > 0) changed = true;

  return changed;
}

/** Demo rent QR images when the admin has not uploaded them yet. */
function ensureDemoQr() {
  let changed = false;
  for (const key of ['payment_qr_url', 'payment_qr_url_2']) {
    const existing = one('SELECT value FROM app_settings WHERE key = ?', [key]);
    if (!existing) {
      run('INSERT INTO app_settings (key, value) VALUES (?, ?)', [key, DEMO_QR_URL]);
      changed = true;
    }
  }
  return changed;
}

/** Adds the demo staff rows to a database that has none. */
export function ensureStaff() {
  const total = one('SELECT COUNT(*) AS total FROM staff').total;
  if (total > 0) return false;

  const caretaker = one("SELECT id FROM users WHERE role = 'caretaker' ORDER BY created_at LIMIT 1");

  insertStaff({
    id: newId(),
    name: 'Ramesh Pawar',
    role: 'Watchman',
    phone: '9822011223',
    aadharNumber: '5511 2233 4455',
    monthlySalary: 15000,
    employmentType: 'FullTime',
    joinDate: '2024-04-01',
    address: 'Room 1, Sadguru Residency',
    userId: caretaker?.id ?? null,
  });

  insertStaff({
    id: newId(),
    name: 'Sunita More',
    role: 'Cleaner',
    phone: '9765443322',
    monthlySalary: 9000,
    employmentType: 'PartTime',
    joinDate: '2025-01-15',
    address: 'Kothrud, Pune',
  });

  return true;
}

export function seedIfEmpty() {
  const total = one('SELECT COUNT(*) AS total FROM users').total;
  if (total > 0) {
    const adminAdded = ensureAdmin();
    ensureStaff();
    ensureDemoFlat();
    ensureDemoQr();
    return { seeded: false, adminAdded };
  }
  return seedWithDemoQr({ ...seed(), adminAdded: false });
}

function seedWithDemoQr(result) {
  ensureDemoQr();
  return result;
}

// Run directly: node src/db/seed.js --force
if (process.argv[1] && process.argv[1].endsWith('seed.js')) {
  const force = process.argv.includes('--force');
  const result = seed({ force });
  const flats = all('SELECT COUNT(*) AS total FROM flats')[0].total;
  console.log('[seed]', result, 'flats in database:', flats);
}
