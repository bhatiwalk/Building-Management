import { badRequest, notFound } from '../../http/respond.js';
import { currentPeriod, newId, periodLabel } from '../../utils/id.js';
import { hashPassword } from '../../utils/password.js';
import { Checker, number, text } from '../../utils/validate.js';
import * as users from '../../models/user.model.js';
import * as flats from '../../models/flat.model.js';
import * as rent from '../../models/rent.model.js';
import * as complaints from '../../models/complaint.model.js';
import * as notices from '../../models/notice.model.js';
import * as visitors from '../../models/visitor.model.js';
import * as tankers from '../../models/tanker.model.js';
import * as staff from '../../models/staff.model.js';
import * as expenses from '../../models/expense.model.js';
import * as waterBills from '../../models/waterBill.model.js';
import * as parking from '../../models/parking.model.js';
import * as vendors from '../../models/vendor.model.js';
import { setSetting } from '../../models/setting.model.js';
import { QR_SETTING_KEYS, getPaymentQrs, normalizeQrSlot, paymentQrForFlat } from '../../utils/paymentQr.js';
import * as leaving from '../../models/leaving.model.js';
import * as lightBills from '../../models/lightBill.model.js';
import { notifyFlatTenant, notifyRoles, notifyUser } from '../notifications/notifications.service.js';
import { nextBillPeriod, rentCycle, withCycle } from '../../utils/rentCycle.js';
import {
  complaintDto,
  expenseDto,
  flatDto,
  noticeDto,
  parkingDto,
  personDto,
  rentDto,
  staffDto,
  tankerDto,
  vendorDto,
  visitorDto,
  waterBillDto,
} from '../shared/people.js';

export const FLAT_TYPES = ['1 BHK', '2 BHK', '3 BHK', '4 BHK', 'Shop', 'Office'];
export const FLAT_STATUS = ['Active', 'Vacant', 'Pending'];
export const STAFF_ROLES = ['Watchman', 'Cleaner', 'Plumber', 'Electrician', 'Manager', 'Gardener', 'Other'];
export const EMPLOYMENT_TYPES = ['FullTime', 'PartTime', 'Contract'];
export const COMPLAINT_STATUS = ['Open', 'In Progress', 'Closed'];
export const PRIORITIES = ['Low', 'Medium', 'High'];
export const PAY_METHODS = ['Cash', 'Card', 'UPI'];
export const PEOPLE_STATUS = ['Pending', 'Active', 'Blocked'];
export const USER_ROLES = ['admin', 'tenant', 'caretaker', 'owner'];
export const ROLE_LABELS = { admin: 'Admin', tenant: 'Tenant', caretaker: 'Staff', owner: 'Owner' };
export const EXPENSE_CATEGORIES = ['Maintenance', 'Repairs', 'Electricity', 'Water', 'Cleaning', 'Lift', 'Security', 'Parking', 'Other'];
export const WATER_BILL_STATUS = ['Paid', 'Pending'];

const today = () => new Date().toISOString().slice(0, 10);

function userDto(row) {
  const staffRow = row.role === 'caretaker' ? staff.findByUserId(row.id) : null;
  return {
    ...personDto(row),
    roleLabel: ROLE_LABELS[row.role] ?? row.role,
    workLabel: row.flat_number ? `Flat ${row.flat_number}` : row.staff_role || staffRow?.role || null,
  };
}

function mustBeAdminSelfProtected(id, actorId) {
  const target = users.findById(id);
  if (!target) throw notFound('Login not found');
  if (target.role === 'admin' && users.countByRole('admin') <= 1) throw badRequest('The last admin cannot be changed');
  if (id === actorId && target.role === 'admin') throw badRequest('You cannot block or delete your own admin login');
  return target;
}

function tenantDto(user) {
  const flat = user.flat_number ? flats.findByNumber(user.flat_number) : null;
  return { ...personDto(user), flat: flatDto(flat) };
}

function mustBePeriod(value) {
  const period = /^\d{4}-\d{2}$/.test(String(value ?? '')) ? String(value) : currentPeriod();
  return period;
}

/* ------------------------------------------------------------------ */
/* Dashboard                                                           */
/* ------------------------------------------------------------------ */

export function dashboard() {
  const period = currentPeriod();
  const flatStats = flats.countByStatus();
  const rentTotals = rent.sumByPeriod(period) ?? {};
  const complaintStats = complaints.countByStatus() ?? {};
  const tankerMonth = tankers.countMonth() ?? {};
  const pending = users.listPending();

  const flatRows = flats.listAll();
  const payments = new Map(rent.listByPeriod(period).map((row) => [row.flat_number, row]));
  const monthRows = flatRows.map((flat) =>
    rentDto(payments.get(flat.flat_number) ?? null, { checkInDate: flat.check_in_date, dueDate: flat.due_date }),
  );
  const overdueRows = flatRows
    .map((flat) => rentDto(payments.get(flat.flat_number), { checkInDate: flat.check_in_date, dueDate: flat.due_date }))
    .filter((row) => row && row.status === 'Overdue');
  const depositTotal = flatRows.reduce((sum, flat) => sum + (flat.security_deposit || 0), 0);
  const waterBillRows = waterBills.listAll();
  const thisMonthBills = waterBillRows.filter((row) => row.month === period);
  const waterExpense =
    thisMonthBills.reduce((sum, row) => sum + row.amount, 0) + (tankerMonth.amount ?? 0);
  const monthExpense = expenses.listAll()
    .filter((row) => String(row.expense_date).startsWith(period))
    .reduce((sum, row) => sum + row.amount, 0);
  const netIncome = (rentTotals.collected ?? 0) - waterExpense - monthExpense;

  return {
    period,
    periodLabel: periodLabel(period),
    flats: {
      total: flatStats.total ?? 0,
      occupied: flatStats.occupied ?? 0,
      vacant: flatStats.vacant ?? 0,
    },
    rent: {
      collected: rentTotals.collected ?? 0,
      pending: rentTotals.pending ?? 0,
      paidCount: rentTotals.paidCount ?? 0,
      pendingCount: (rentTotals.total ?? 0) - (rentTotals.paidCount ?? 0),
      total: rentTotals.total ?? 0,
    },
    overdueRent: {
      count: overdueRows.length,
      amount: overdueRows.reduce((sum, row) => sum + row.amount, 0),
    },
    waterExpense,
    totalDeposit: depositTotal,
    depositTenantCount: flatRows.filter((row) => row.tenant_name).length,
    netIncome,
    rentStatus: flatRows.map((flat, i) => ({
      flatNumber: flat.flat_number,
      tenantName: flat.tenant_name,
      amount: monthRows[i]?.amount ?? flat.monthly_rent,
      status: monthRows[i]?.status ?? (flat.status === 'Active' ? 'Pending' : 'Vacant'),
    })),
    complaints: {
      total: complaintStats.total ?? 0,
      open: complaintStats.open ?? 0,
      inProgress: complaintStats.inProgress ?? 0,
      closed: complaintStats.closed ?? 0,
    },
    people: {
      tenants: users.countByRole('tenant'),
      owners: users.countByRole('owner'),
      caretakers: users.countByRole('caretaker'),
      staff: staff.countActive(),
      pending: pending.length,
    },
    visitorsToday: visitors.countToday(),
    tankersThisMonth: { count: tankerMonth.total ?? 0, amount: tankerMonth.amount ?? 0 },
    notices: notices.countAll(),
    pendingRequests: pending.map(tenantDto),
  };
}

/* ------------------------------------------------------------------ */
/* Flats                                                               */
/* ------------------------------------------------------------------ */

/* The QR a flat's members effectively see, plus its label. */
function flatQrExtra(row, allFlats = null) {
  const qr = paymentQrForFlat(row, allFlats);
  return {
    paymentQrEffectiveSlot: qr.slot,
    paymentQrLabel: `QR ${qr.slot}`,
    paymentQrUrl: qr.url,
  };
}

function readFlat(body, { existing = null } = {}) {
  const flatNumber = text(body.flatNumber) ?? existing?.flat_number ?? null;
  const flatType = text(body.flatType) ?? existing?.flat_type ?? '2 BHK';
  const status = text(body.status) ?? existing?.status ?? 'Vacant';
  // '' / absent on create = Auto (half-half). On edit, an absent
  // field keeps the saved assignment; '' clears it back to Auto.
  const paymentQrSlotRaw = body.paymentQrSlot === undefined
    ? (existing?.payment_qr_slot ?? '')
    : String(body.paymentQrSlot ?? '').trim();
  const paymentQrSlot = normalizeQrSlot(paymentQrSlotRaw);

  const check = new Checker();
  check.required('flatNumber', flatNumber, 'Flat number is required');
  check.oneOf('flatType', flatType, FLAT_TYPES);
  check.oneOf('status', status, FLAT_STATUS);
  check.oneOf('paymentQrSlot', paymentQrSlotRaw, ['', '1', '2']);
  check.int('monthlyRent', body.monthlyRent);
  check.int('securityDeposit', body.securityDeposit);
  check.date('checkInDate', body.checkInDate);
  check.date('leaseEndDate', body.leaseEndDate);
  check.date('dueDate', body.dueDate);
  check.phone('phone', body.phone);

  if (flatNumber && !existing && flats.findByNumber(flatNumber)) {
    check.fields.flatNumber = 'This flat already exists';
  }
  if (flatNumber && existing && flatNumber !== existing.flat_number && flats.findByNumber(flatNumber)) {
    check.fields.flatNumber = 'This flat already exists';
  }
  check.throwIfAny();

  return {
    flatNumber,
    flatType,
    status,
    tenantName: text(body.tenantName),
    phone: text(body.phone),
    aadharNumber: text(body.aadharNumber),
    emergencyContact: text(body.emergencyContact),
    monthlyRent: number(body.monthlyRent),
    securityDeposit: number(body.securityDeposit),
    checkInDate: text(body.checkInDate),
    leaseEndDate: text(body.leaseEndDate),
    dueDate: text(body.dueDate),
    paymentQrSlot: paymentQrSlot ? String(paymentQrSlot) : null,
    members: text(body.members),
    notes: text(body.notes),
  };
}

export function listFlats() {
  const period = currentPeriod();
  const payments = new Map(rent.listByPeriod(period).map((row) => [row.flat_number, row]));
  const stats = flats.countByStatus() ?? {};
  const allFlats = flats.listAll();

  return {
    period,
    stats: {
      total: stats.total ?? 0,
      occupied: stats.occupied ?? 0,
      vacant: stats.vacant ?? 0,
    },
    ...getPaymentQrs(),
    flats: allFlats.map((row) =>
      flatDto(row, {
        currentRent: rentDto(payments.get(row.flat_number), { checkInDate: row.check_in_date, dueDate: row.due_date }),
        rentCycle: rentCycle(row.check_in_date, new Date(), row.due_date),
        ...flatQrExtra(row, allFlats),
      }),
    ),
  };
}

export function createFlat(body) {
  const data = readFlat(body);
  const id = newId();
  flats.insertFlat({ id, ...data });
  const flat = flats.findById(id);
  if (data.status === 'Vacant') notifyVacantFlat(flat);
  return { flat: flatDto(flat, flatQrExtra(flat)) };
}

export function notifyVacantFlatById(id) {
  const flat = flats.findById(id);
  if (!flat) throw notFound('Flat not found');
  if (flat.status !== 'Vacant') throw badRequest('This flat is not vacant');
  notifyVacantFlat(flat);
  return { notified: true, flatNumber: flat.flat_number };
}

export function updateFlat(id, body) {
  const existing = flats.findById(id);
  if (!existing) throw notFound('Flat not found');

  const data = readFlat(body, { existing });
  const patch = {};
  for (const [key, value] of Object.entries(data)) {
    if (body[key] !== undefined) patch[key] = value;
  }
  flats.updateFlat(id, patch);
  const updatedFlat = flats.findById(id);
  if (updatedFlat.status === 'Vacant' && existing.status !== 'Vacant') {
    notifyVacantFlat(updatedFlat);
  }
  return { flat: flatDto(updatedFlat, flatQrExtra(updatedFlat)) };
}

/**
 * The admin sets the rent due date of each flat in one go.
 * The day of the date is used for every month.
 */
export function setDueDates(body) {
  const list = Array.isArray(body?.dueDates) ? body.dueDates : [];
  const check = new Checker();
  const rows = [];

  for (const item of list) {
    const flat = flats.findByNumber(text(item?.flatNumber));
    if (!flat) continue;
    check.date(`flat-${flat.flat_number}`, item.dueDate);
    rows.push({ flat, dueDate: text(item.dueDate) });
  }
  check.throwIfAny();

  for (const row of rows) flats.updateFlat(row.flat.id, { dueDate: row.dueDate });
  return { flats: flats.listAll().map((row) => flatDto(row)) };
}

export function deleteFlat(id) {
  const existing = flats.findById(id);
  if (!existing) throw notFound('Flat not found');

  flats.removeFlat(id);
  // The login of a removed flat stays, but without a flat.
  for (const user of users.listByRole('tenant')) {
    if (user.flat_number === existing.flat_number) {
      users.updateUser(user.id, { flatNumber: null });
    }
  }
  return { deleted: true, flatNumber: existing.flat_number };
}

/* ------------------------------------------------------------------ */
/* Tenants                                                             */
/* ------------------------------------------------------------------ */

function linkFlat(flatNumber, data) {
  const flat = flats.findByNumber(flatNumber);
  if (!flat) return;
  flats.updateFlat(flat.id, {
    tenantName: data.tenantName ?? null,
    phone: data.phone ?? null,
    aadharNumber: data.aadharNumber ?? null,
    emergencyContact: data.emergencyContact ?? null,
    members: data.members ?? null,
    checkInDate: data.checkInDate ?? null,
    leaseEndDate: data.leaseEndDate ?? null,
    ...(data.monthlyRent !== undefined ? { monthlyRent: data.monthlyRent } : {}),
    status: data.status === 'Active' ? 'Active' : flat.status === 'Vacant' ? 'Pending' : flat.status,
  });
}

/** Broadcast a vacant flat to staff and flat members (owner/admin only see the module). */
function notifyVacantFlat(flat) {
  if (!flat) return;
  notifyRoles(['caretaker', 'tenant'], {
    type: 'vacant_flat',
    title: 'Flat available for rent',
    body: `Flat ${flat.flat_number}`,
  });
}

function unlinkFlat(flatNumber) {
  if (!flatNumber) return;
  const flat = flats.findByNumber(flatNumber);
  if (!flat) return;
  const wasVacant = flat.status === 'Vacant';
  flats.updateFlat(flat.id, {
    tenantName: null,
    phone: null,
    aadharNumber: null,
    emergencyContact: null,
    members: null,
    checkInDate: null,
    leaseEndDate: null,
    status: 'Vacant',
  });
  if (!wasVacant) notifyVacantFlat(flats.findByNumber(flatNumber));
}

export function listTenants() {
  return {
    tenants: users.listByRole('tenant').map(tenantDto),
    pending: users.listPending().map(tenantDto),
  };
}

export function createTenant(body) {
  const fullName = text(body.fullName);
  const email = text(body.email);
  const flatNumber = text(body.flatNumber);
  const password = String(body.password ?? '');
  const status = text(body.status) ?? 'Active';

  const check = new Checker();
  check.required('fullName', fullName, 'Name is required');
  check.email('email', email);
  check.phone('phone', body.phone);
  check.password('password', password);
  check.oneOf('status', status, PEOPLE_STATUS);
  if (flatNumber && !flats.findByNumber(flatNumber)) {
    check.fields.flatNumber = 'Choose a flat from the list';
  }
  if (email && users.emailTaken(email)) check.fields.email = 'This email already has a login';
  check.throwIfAny();

  const id = newId();
  users.insertUser({
    id,
    fullName,
    email,
    phone: text(body.phone),
    role: 'tenant',
    flatNumber,
    aadharNumber: text(body.aadharNumber),
    address: text(body.address),
    emergencyContact: text(body.emergencyContact),
    members: text(body.members),
    notes: text(body.notes),
    status,
    passwordHash: hashPassword(password),
  });

  if (flatNumber) {
    const flat = flats.findByNumber(flatNumber);
    flats.updateFlat(flat.id, {
      tenantName: fullName,
      phone: text(body.phone),
      aadharNumber: text(body.aadharNumber),
      emergencyContact: text(body.emergencyContact),
      members: text(body.members),
      checkInDate: text(body.checkInDate),
      leaseEndDate: text(body.leaseEndDate),
      ...(text(body.monthlyRent) ? { monthlyRent: number(body.monthlyRent) } : {}),
      status: status === 'Active' ? 'Active' : 'Pending',
    });
  }

  return { tenant: tenantDto(users.findById(id)) };
}

export function updateTenant(id, body) {
  const existing = users.findById(id);
  if (!existing || existing.role !== 'tenant') throw notFound('Flat member not found');

  const email = text(body.email) ?? existing.email;
  if (users.emailTaken(email, id)) {
    throw badRequest('Please check the highlighted fields', {
      fields: { email: 'This email already has a login' },
    });
  }

  const patch = {};
  const map = ['fullName', 'phone', 'address', 'aadharNumber', 'emergencyContact', 'members', 'notes', 'status', 'flatNumber'];
  for (const key of map) {
    if (body[key] !== undefined) patch[key] = text(body[key]);
  }
  if (body.email !== undefined) patch.email = String(email).trim().toLowerCase();
  if (body.password) {
    if (String(body.password).length < 8) {
      throw badRequest('Please check the highlighted fields', {
        fields: { password: 'Use at least 8 characters' },
      });
    }
    patch.passwordHash = hashPassword(String(body.password));
  }
  if (patch.status) patch.isActive = patch.status === 'Active' ? 1 : 0;

  users.updateUser(id, patch);

  const updated = users.findById(id);
  const flatNumber = updated.flat_number;
  if (body.flatNumber !== undefined && body.flatNumber !== existing.flat_number) {
    unlinkFlat(existing.flat_number);
  }
  if (flatNumber) {
    const flat = flats.findByNumber(flatNumber);
    if (flat) {
      flats.updateFlat(flat.id, {
        tenantName: updated.full_name,
        phone: updated.phone,
        aadharNumber: updated.aadhar_number ?? flat.aadhar_number,
        emergencyContact: updated.emergency_contact ?? flat.emergency_contact,
        members: updated.members ?? flat.members,
        checkInDate: text(body.checkInDate) ?? flat.check_in_date,
        leaseEndDate: text(body.leaseEndDate) ?? flat.lease_end_date,
        ...(text(body.monthlyRent) ? { monthlyRent: number(body.monthlyRent) } : {}),
        status: updated.status === 'Active' ? 'Active' : flat.status,
      });
    }
  }

  return { tenant: tenantDto(users.findById(id)) };
}

export function approveTenant(id) {
  const existing = users.findById(id);
  if (!existing || existing.role !== 'tenant') throw notFound('Flat member not found');

  users.setStatus(id, 'Active');
  if (existing.flat_number) {
    const flat = flats.findByNumber(existing.flat_number);
    if (flat) {
      flats.updateFlat(flat.id, {
        tenantName: existing.full_name,
        phone: existing.phone,
        emergencyContact: existing.emergency_contact,
        members: existing.members,
        status: 'Active',
      });
    }
  }
  return { tenant: tenantDto(users.findById(id)) };
}

export function deleteTenant(id) {
  const existing = users.findById(id);
  if (!existing || existing.role !== 'tenant') throw notFound('Flat member not found');

  unlinkFlat(existing.flat_number);
  users.removeUser(id);
  return { deleted: true };
}

/* ------------------------------------------------------------------ */
/* Staff (caretaker logins included)                                   */
/* ------------------------------------------------------------------ */

export function listStaff() {
  const logins = new Map(users.listByRole('caretaker').map((row) => [row.id, row]));
  return {
    staff: staff.listAll().map((row) => staffDto(row, logins.get(row.user_id))),
    roles: STAFF_ROLES,
    employmentTypes: EMPLOYMENT_TYPES,
  };
}

function readStaff(body, existing = null) {
  const name = text(body.name) ?? existing?.name ?? null;
  const role = text(body.role) ?? existing?.role ?? 'Watchman';
  const employmentType = text(body.employmentType) ?? existing?.employment_type ?? 'FullTime';

  const check = new Checker();
  check.required('name', name, 'Name is required');
  check.oneOf('role', role, STAFF_ROLES);
  check.oneOf('employmentType', employmentType, EMPLOYMENT_TYPES);
  check.int('monthlySalary', body.monthlySalary);
  check.phone('phone', body.phone);
  check.date('joinDate', body.joinDate);
  check.throwIfAny();

  return {
    name,
    role,
    employmentType,
    phone: text(body.phone),
    aadharNumber: text(body.aadharNumber),
    monthlySalary: number(body.monthlySalary),
    joinDate: text(body.joinDate),
    address: text(body.address),
    notes: text(body.notes),
    isActive: body.isActive === undefined ? true : Boolean(body.isActive),
  };
}

function saveStaffLogin(userId, body, staffRole) {
  const email = text(body.email);
  const password = String(body.password ?? '');

  if (!email && !password) return userId ?? null;

  if (userId) {
    const patch = {};
    if (email) {
      if (users.emailTaken(email, userId)) {
        throw badRequest('Please check the highlighted fields', {
          fields: { email: 'This email already has a login' },
        });
      }
      patch.email = email.toLowerCase();
    }
    if (password) {
      if (password.length < 8) {
        throw badRequest('Please check the highlighted fields', {
          fields: { password: 'Use at least 8 characters' },
        });
      }
      patch.passwordHash = hashPassword(password);
    }
    patch.staffRole = staffRole;
    users.updateUser(userId, patch);
    return userId;
  }

  const check = new Checker();
  check.email('email', email);
  check.password('password', password);
  if (email && users.emailTaken(email)) check.fields.email = 'This email already has a login';
  check.throwIfAny();

  const id = newId();
  users.insertUser({
    id,
    fullName: text(body.name),
    email,
    phone: text(body.phone),
    role: 'caretaker',
    staffRole,
    joinDate: text(body.joinDate),
    address: text(body.address),
    notes: text(body.notes),
    status: 'Active',
    passwordHash: hashPassword(password),
  });
  return id;
}

export function createStaff(body) {
  const data = readStaff(body);
  const id = newId();
  const userId = saveStaffLogin(null, body, data.role);
  staff.insertStaff({ id, ...data, userId });
  return { staff: staffDto(staff.findById(id)) };
}

export function updateStaff(id, body) {
  const existing = staff.findById(id);
  if (!existing) throw notFound('Staff member not found');

  const data = readStaff(body, existing);
  const userId = saveStaffLogin(existing.user_id, body, data.role);

  const patch = {};
  for (const key of Object.keys(data)) {
    if (body[key] !== undefined || ['role', 'employmentType'].includes(key)) patch[key] = data[key];
  }
  if (body.isActive !== undefined) patch.isActive = data.isActive ? 1 : 0;
  patch.userId = userId;

  staff.updateStaff(id, patch);
  return { staff: staffDto(staff.findById(id)) };
}

export function deleteStaff(id) {
  const existing = staff.findById(id);
  if (!existing) throw notFound('Staff member not found');

  if (existing.user_id) users.removeUser(existing.user_id);
  staff.removeStaff(id);
  return { deleted: true };
}

/* ------------------------------------------------------------------ */
/* Owners                                                              */
/* ------------------------------------------------------------------ */

export function listOwners() {
  return { owners: users.listByRole('owner').map(personDto) };
}

export function createOwner(body) {
  const fullName = text(body.fullName);
  const email = text(body.email);
  const password = String(body.password ?? '');
  const status = text(body.status) ?? 'Active';

  const check = new Checker();
  check.required('fullName', fullName, 'Name is required');
  check.email('email', email);
  check.password('password', password);
  check.phone('phone', body.phone);
  check.oneOf('status', status, PEOPLE_STATUS);
  if (email && users.emailTaken(email)) check.fields.email = 'This email already has a login';
  check.throwIfAny();

  const id = newId();
  users.insertUser({
    id,
    fullName,
    email,
    phone: text(body.phone),
    role: 'owner',
    address: text(body.address),
    aadharNumber: text(body.aadharNumber),
    notes: text(body.notes),
    status,
    passwordHash: hashPassword(password),
  });

  return { owner: personDto(users.findById(id)) };
}

export function updateOwner(id, body) {
  const existing = users.findById(id);
  if (!existing || existing.role !== 'owner') throw notFound('Building owner not found');

  const email = text(body.email) ?? existing.email;
  if (users.emailTaken(email, id)) {
    throw badRequest('Please check the highlighted fields', {
      fields: { email: 'This email already has a login' },
    });
  }

  const patch = {};
  for (const key of ['fullName', 'phone', 'address', 'aadharNumber', 'notes', 'status']) {
    if (body[key] !== undefined) patch[key] = text(body[key]);
  }
  if (body.email !== undefined) patch.email = String(email).trim().toLowerCase();
  if (body.password) {
    if (String(body.password).length < 8) {
      throw badRequest('Please check the highlighted fields', {
        fields: { password: 'Use at least 8 characters' },
      });
    }
    patch.passwordHash = hashPassword(String(body.password));
  }
  if (patch.status) patch.isActive = patch.status === 'Active' ? 1 : 0;

  users.updateUser(id, patch);
  return { owner: personDto(users.findById(id)) };
}

export function deleteOwner(id) {
  const existing = users.findById(id);
  if (!existing || existing.role !== 'owner') throw notFound('Building owner not found');
  users.removeUser(id);
  return { deleted: true };
}

/* ------------------------------------------------------------------ */
/* Rent                                                                */
/* ------------------------------------------------------------------ */

export function listRent(period) {
  const value = mustBePeriod(period);
  const allFlats = flats.listAll();
  const flatRows = new Map(allFlats.map((row) => [row.flat_number, row]));
  const rows = rent.listByPeriod(value);
  const enriched = rows.map((row) => {
    const flat = flatRows.get(row.flat_number);
    return rentDto(row, {
      tenantName: flat?.tenant_name ?? null,
      monthlyRent: flat?.monthly_rent ?? 0,
      checkInDate: flat?.check_in_date ?? null,
      dueDate: flat?.due_date ?? null,
      paymentQrSlot: flat?.payment_qr_slot ?? null,
      ...(flat ? flatQrExtra(flat, allFlats) : { paymentQrEffectiveSlot: 1, paymentQrLabel: 'QR 1' }),
    });
  });
  const overdue = enriched.filter((row) => row.status === 'Overdue');

  return {
    period: value,
    periodLabel: periodLabel(value),
    totals: rent.sumByPeriod(value) ?? { total: 0, paidCount: 0, collected: 0, pending: 0 },
    overdue: {
      count: overdue.length,
      amount: overdue.reduce((sum, row) => sum + row.amount, 0),
      flats: overdue.map((row) => row.flatNumber),
    },
    payments: enriched,
    methods: PAY_METHODS,
    ...getPaymentQrs(),
  };
}

export function generateRent(body) {
  const period = mustBePeriod(body.period);
  let created = 0;

  for (const flat of flats.listAll()) {
    if (flat.status !== 'Active') continue;
    const result = rent.insertRentIfMissing({
      id: newId(),
      flatNumber: flat.flat_number,
      period,
      amount: flat.monthly_rent,
      status: 'Pending',
    });
    created += result.changes ?? 0;
  }

  return { period, periodLabel: periodLabel(period), created };
}

/**
 * Payment Approvals screen: every screenshot a flat member uploaded,
 * newest first. Approving uses payRent with status Paid; rejecting
 * uses payRent with status Pending, which clears the submission.
 */
export function listPaymentApprovals(period) {
  const value = period && /^\d{4}-\d{2}$/.test(String(period)) ? String(period) : null;
  const flatRows = new Map(flats.listAll().map((row) => [row.flat_number, row]));
  const payments = rent.listAwaitingApproval(value).map((row) => rentDto(row, {
    tenantName: flatRows.get(row.flat_number)?.tenant_name ?? null,
    checkInDate: flatRows.get(row.flat_number)?.check_in_date ?? null,
    dueDate: flatRows.get(row.flat_number)?.due_date ?? null,
  }));
  return {
    period: value,
    count: payments.length,
    totalAmount: payments.reduce((sum, row) => sum + row.amount, 0),
    payments,
    methods: PAY_METHODS,
  };
}

export function payRent(id, body) {
  const existing = rent.findById(id);
  if (!existing) throw notFound('Rent record not found');

  const status = text(body.status) ?? 'Paid';
  if (!['Pending', 'Paid', 'Overdue'].includes(status)) throw badRequest('Choose a valid status');

  const method = text(body.method);
  if (method && !PAY_METHODS.includes(method)) throw badRequest('Choose a valid payment method');

  const patch = {
    status,
    method,
    paidDate: status === 'Paid' ? text(body.paidDate) ?? existing.paid_date ?? today() : null,
    // The member uploads a screenshot first. The admin approves it and
    // the screenshot stays on the paid record. An undo clears the
    // "waiting for approval" marker so the member can submit again.
    screenshotUrl: body.screenshotUrl !== undefined
      ? text(body.screenshotUrl)
      : (status === 'Paid' ? existing.screenshot_url ?? null : null),
    submittedAt: body.submittedAt !== undefined
      ? text(body.submittedAt)
      : (status === 'Paid' ? existing.submitted_at ?? null : null),
    notes: text(body.notes) ?? existing.notes,
    receiptNo: text(body.receiptNo) ?? existing.receipt_no
      ?? (status === 'Paid' ? `R-${existing.period.replace('-', '')}-${existing.flat_number}` : null),
  };

  const wasAwaiting = Boolean(existing.submitted_at) && existing.status !== 'Paid';
  rent.updateRent(id, patch);
  if (wasAwaiting && status === 'Paid') {
    const parts = [
      `Flat ${existing.flat_number}`,
      `₹${existing.amount} · ${existing.period}`,
      method ?? existing.method,
    ].filter(Boolean);
    notifyFlatTenant(existing.flat_number, {
      type: 'rent_approved',
      title: 'Rent collected successfully',
      body: parts.join(' · '),
    });
  } else if (wasAwaiting && status !== 'Paid') {
    notifyFlatTenant(existing.flat_number, {
      type: 'rent_rejected',
      title: 'Payment not approved',
      body: `Flat ${existing.flat_number} rent payment for ${existing.period} was not approved. Please upload the screenshot again.`,
    });
  }

  // After a payment is collected, create next month's bill for this flat
  // and roll the flat's due date in the panel to that next month.
  // Example: due date 2026-12-02, December bill paid -> due date 2027-01-02.
  // The day stays the same; only the month moves. It never moves backwards,
  // so approving an older bill cannot undo a later roll.
  let nextBill = null;
  if (status === 'Paid') {
    const flat = flats.findByNumber(existing.flat_number);
    const nextPeriod = nextBillPeriod(existing.period);
    if (flat && flat.status === 'Active' && nextPeriod) {
      let dueDate = flat.due_date ?? null;
      if (dueDate) {
        const day = Number(String(dueDate).slice(8, 10));
        const [rollYear, rollMonth] = nextPeriod.split('-').map(Number);
        const lastDay = new Date(Date.UTC(rollYear, rollMonth, 0)).getUTCDate();
        const rolled = `${rollYear}-${String(rollMonth).padStart(2, '0')}-${String(Math.min(day, lastDay)).padStart(2, '0')}`;
        if (rolled > dueDate) {
          flats.updateFlat(flat.id, { dueDate: rolled });
          dueDate = rolled;
        }
      }

      const result = rent.insertRentIfMissing({
        id: newId(),
        flatNumber: flat.flat_number,
        period: nextPeriod,
        amount: flat.monthly_rent,
        status: 'Pending',
      });
      nextBill = {
        period: nextPeriod,
        created: (result.changes ?? 0) > 0,
        dueDate: rentDto(rent.findPeriod(flat.flat_number, nextPeriod), {
          checkInDate: flat.check_in_date,
          dueDate,
        })?.dueDate ?? null,
      };
    }
  }

  return { payment: rentDto(rent.findById(id)), nextBill };
}

function leavingDto(row) {
  if (!row) return null;
  return {
    id: row.id,
    flatNumber: row.flat_number,
    tenantName: row.tenant_name,
    leavingDate: row.leaving_date,
    reason: row.reason,
    phone: row.phone,
    status: row.status,
    createdAt: row.created_at,
  };
}

/* Light bill photos uploaded by staff. Shown in the Light Bills
   module in both the admin panel and the owner's mobile panel. */
function lightBillDto(row) {
  if (!row) return null;
  return {
    id: row.id,
    imageUrl: row.image_url,
    note: row.note,
    uploadedBy: row.uploaded_by,
    staffName: row.staff_name,
    status: row.status,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

export function listLightBills() {
  const rows = lightBills.listAll().map(lightBillDto);
  return {
    lightBills: rows,
    pending: rows.filter((row) => row.status === 'Pending').length,
  };
}

export function setLightBillStatus(id, body) {
  const existing = lightBills.findById(id);
  if (!existing) throw notFound('Light bill upload not found');
  const status = text(body.status);
  if (!['Pending', 'Approved'].includes(status)) throw badRequest('Choose a valid status');
  lightBills.setStatus(id, status);
  if (status === 'Approved') {
    notifyUser(existing.uploaded_by, 'lightbill_approved', 'Light bill approved',
      'Your light bill photo was approved by the office.');
  }
  return { lightBill: lightBillDto(lightBills.findById(id)) };
}

export function deleteLightBill(id) {
  const existing = lightBills.findById(id);
  if (!existing) throw notFound('Light bill upload not found');
  lightBills.removeLightBill(id);
  notifyUser(existing.uploaded_by, 'lightbill_rejected', 'Light bill not approved',
    'Your light bill photo was removed by the office. Please upload again.');
  return { deleted: true };
}

export function listLeaving() {
  return {
    leaving: leaving.listAll().map(leavingDto),
    pending: leaving.listAll().filter((row) => row.status === 'Pending').length,
  };
}

export function setLeavingStatus(id, body) {
  const existing = leaving.findById(id);
  if (!existing) throw notFound('Leaving request not found');
  const status = text(body.status);
  if (!['Pending', 'Approved', 'Rejected'].includes(status)) throw badRequest('Choose a valid status');
  leaving.updateLeaving(id, { status });
  notifyFlatTenant(existing.flat_number, {
    type: 'leaving_status',
    title: `Leaving request ${status}`,
    body: `Your leaving request for ${existing.leaving_date} was ${status.toLowerCase()}.`,
  });
  return { leaving: leavingDto(leaving.findById(id)) };
}

export function getPaymentQr() {
  return getPaymentQrs();
}

/** Uploads into slot 1 (old key, default) or slot 2 (?slot=2). */
export function setPaymentQr(url, slot = 1) {
  const qrSlot = normalizeQrSlot(slot) ?? (String(slot ?? '').trim() === '' ? 1 : null);
  if (!qrSlot) throw badRequest('Choose QR 1 or QR 2');
  setSetting(QR_SETTING_KEYS[qrSlot], url);
  return { ...getPaymentQrs(), slot: qrSlot };
}

/**
 * The admin/owner decides which QR a flat's members see.
 * Body: { assignments: [{ flatNumber, paymentQrSlot: '1'|'2'|'' }] }
 *       { flatNumber, paymentQrSlot } for one flat,
 *       { mode: 'half' } to split the active flats half QR 1 / half QR 2,
 *       { mode: 'auto' } to clear every assignment (automatic half-half).
 * An empty slot means Auto.
 */
export function setPaymentQrAssignments(body) {
  const check = new Checker();

  if (body?.mode === 'half' || body?.mode === 'auto') {
    const all = flats.listAll();
    const active = all.filter((row) => row.status === 'Active');
    const pool = active.length ? active : all;
    const half = Math.ceil(pool.length / 2);
    for (const flat of all) {
      if (body.mode === 'auto') {
        flats.updateFlat(flat.id, { paymentQrSlot: null });
      } else if (pool.some((row) => row.id === flat.id)) {
        const index = pool.findIndex((row) => row.id === flat.id);
        flats.updateFlat(flat.id, { paymentQrSlot: index < half ? '1' : '2' });
      }
    }
  } else {
    const list = Array.isArray(body?.assignments)
      ? body.assignments
      : body?.flatNumber
        ? [body]
        : [];
    if (!list.length) check.fields.assignments = 'Choose at least one flat';

    const updates = [];
    for (const item of list) {
      const flat = flats.findByNumber(text(item?.flatNumber));
      const raw = String(item?.paymentQrSlot ?? '').trim().toLowerCase();
      const slot = raw === 'auto' ? '' : raw;
      if (!flat) {
        check.fields.flatNumber = `Flat ${item?.flatNumber ?? ''} was not found`;
        continue;
      }
      if (!['', '1', '2'].includes(slot)) {
        check.fields.paymentQrSlot = 'Choose QR 1, QR 2 or Auto';
        continue;
      }
      updates.push({ flat, paymentQrSlot: slot || null });
    }
    check.throwIfAny();

    for (const { flat, paymentQrSlot } of updates) {
      flats.updateFlat(flat.id, { paymentQrSlot });
    }
  }

  const all = flats.listAll();
  return {
    ...getPaymentQrs(),
    flats: all.map((row) => flatDto(row, flatQrExtra(row, all))),
  };
}

export function deleteRentRecord(id) {
  const existing = rent.findById(id);
  if (!existing) throw notFound('Rent record not found');
  rent.removeRent(id);
  return { deleted: true };
}

/* ------------------------------------------------------------------ */
/* Complaints                                                          */
/* ------------------------------------------------------------------ */

export function listComplaints(status = null) {
  const rows = complaints.listAll();
  const wanted = String(status ?? '').trim();
  return {
    complaints: rows
      .filter((row) => !wanted || row.status === wanted)
      .map(complaintDto),
    stats: complaints.countByStatus() ?? { total: 0, open: 0, inProgress: 0, closed: 0 },
    statuses: COMPLAINT_STATUS,
  };
}

export const COMPLAINT_CATEGORIES = ['Water', 'Electricity', 'Plumbing', 'Cleaning', 'Lift', 'Security', 'Noise', 'Other'];
export function createComplaint(body, actorId = null) {
  const flatNumber = text(body.flatNumber);
  const description = text(body.description);
  const category = text(body.category) ?? 'Other';
  const priority = text(body.priority) ?? 'Medium';
  const check = new Checker();
  check.required('flatNumber', flatNumber, 'Choose a flat');
  check.required('description', description, 'Write the complaint');
  check.oneOf('category', category, COMPLAINT_CATEGORIES);
  check.oneOf('priority', priority, PRIORITIES);
  if (flatNumber && !flats.findByNumber(flatNumber)) check.fields.flatNumber = 'Choose a flat from the list';
  check.throwIfAny();
  const id = newId();
  const flat = flats.findByNumber(flatNumber);
  complaints.insertComplaint({ id, flatNumber, tenantName: text(body.tenantName) ?? flat?.tenant_name, category, priority, description });
  notifyRoles(['caretaker', 'owner', 'admin'], {
    type: 'complaint_created',
    title: 'New complaint',
    body: `Flat ${flatNumber} · ${category}: ${description.slice(0, 80)}`,
    excludeUserId: actorId,
  });
  return { complaint: complaintDto(complaints.findById(id)) };
}

export function setComplaintStatus(id, body) {
  const existing = complaints.findById(id);
  if (!existing) throw notFound('Complaint not found');

  const status = text(body.status);
  if (!COMPLAINT_STATUS.includes(status)) throw badRequest('Choose a valid status');

  complaints.updateStatus(id, status);
  const updated = complaints.findById(id);
  notifyFlatTenant(updated?.flat_number, {
    type: 'complaint_status',
    title: 'Complaint status updated',
    body: `${updated?.category ?? 'Complaint'}: status is now ${status}`,
  });
  return { complaint: complaintDto(updated) };
}

/* ------------------------------------------------------------------ */
/* Notices                                                             */
/* ------------------------------------------------------------------ */

export function listNotices() {
  return { notices: notices.listAll().map(noticeDto) };
}

export function createNotice(body, actorId = null) {
  const title = text(body.title);
  const content = text(body.content);

  const check = new Checker();
  check.required('title', title, 'Title is required');
  check.min('title', title, 3, 'Write at least 3 characters');
  check.required('content', content, 'Write the notice text');
  check.min('content', content, 5, 'Write at least 5 characters');
  check.throwIfAny();

  const id = newId();
  notices.insertNotice({ id, title, content, isPinned: Boolean(body.isPinned) });
  notifyRoles(['admin', 'owner', 'caretaker', 'tenant'], {
    type: 'notice_created',
    title,
    body: content.slice(0, 120),
    excludeUserId: actorId,
  });
  return { notice: noticeDto(notices.findById(id)) };
}

export function deleteNotice(id) {
  const existing = notices.findById(id);
  if (!existing) throw notFound('Notice not found');
  notices.removeNotice(id);
  return { deleted: true };
}

/* ------------------------------------------------------------------ */
/* Visitors                                                            */
/* ------------------------------------------------------------------ */

export function listVisitors() {
  return { visitors: visitors.listAll().map(visitorDto) };
}

export function createVisitor(body, staffName = null) {
  const name = text(body.name);

  const check = new Checker();
  check.required('name', name, 'Visitor name is required');
  check.phone('phone', body.phone);
  check.throwIfAny();

  const id = newId();
  visitors.insertVisitor({
    id,
    name,
    phone: text(body.phone),
    vehicleNumber: text(body.vehicleNumber),
    flatNumber: text(body.flatNumber),
    purpose: text(body.purpose),
    staffName: text(body.staffName) ?? staffName,
    checkIn: text(body.checkIn),
  });

  return { visitor: visitorDto(visitors.findById(id)) };
}

export function checkoutVisitor(id) {
  const existing = visitors.findById(id);
  if (!existing) throw notFound('Visitor not found');
  visitors.checkout(id);
  return { visitor: visitorDto(visitors.findById(id)) };
}

export function deleteVisitor(id) {
  const existing = visitors.findById(id);
  if (!existing) throw notFound('Visitor not found');
  visitors.removeVisitor(id);
  return { deleted: true };
}

/* ------------------------------------------------------------------ */
/* Water tankers                                                       */
/* ------------------------------------------------------------------ */

export function listTankers() {
  return { tankers: tankers.listAll().map(tankerDto) };
}

export function listWater() {
  const period = currentPeriod();
  const bills = waterBills.listAll().map(waterBillDto);
  const tankerRows = tankers.listAll().map(tankerDto);
  const monthTanks = tankerRows.filter((row) => String(row.entryDate).startsWith(period));
  const monthTankExpense = monthTanks.reduce((sum, row) => sum + row.amount, 0);
  const monthBillTotal = bills.filter((row) => row.month === period).reduce((sum, row) => sum + row.amount, 0);
  return {
    period,
    bills: { rows: bills, total: bills.reduce((sum, row) => sum + row.amount, 0), pendingCount: bills.filter((row) => row.status === 'Pending').length },
    tankers: { rows: tankerRows, total: tankerRows.reduce((sum, row) => sum + row.amount, 0), count: monthTanks.length, litres: monthTanks.reduce((sum, row) => sum + (row.tankerSize || 0), 0) },
    totalWaterExpense: monthBillTotal + monthTankExpense,
  };
}

export function createTanker(body, createdBy = null) {
  const entryDate = text(body.entryDate) ?? today();
  const paymentStatus = text(body.paymentStatus) ?? 'Pending';

  const check = new Checker();
  check.date('entryDate', entryDate);
  check.int('tankerSize', body.tankerSize);
  check.int('amount', body.amount);
  check.oneOf('paymentStatus', paymentStatus, ['Paid', 'Pending']);
  check.throwIfAny();

  const id = newId();
  tankers.insertTanker({
    id,
    entryDate,
    tankerSize: number(body.tankerSize),
    supplierName: text(body.supplierName),
    driverName: text(body.driverName),
    amount: number(body.amount),
    paymentStatus,
    createdBy,
  });

  return { tanker: tankerDto(tankers.findById(id)) };
}

export function deleteTanker(id) {
  const existing = tankers.findById(id);
  if (!existing) throw notFound('Tanker entry not found');
  tankers.removeTanker(id);
  return { deleted: true };
}

/* ------------------------------------------------------------------ */
/* Expenses                                                          */
/* ------------------------------------------------------------------ */

function readExpense(body, existing = null) {
  const category = text(body.category) ?? existing?.category ?? null;
  const expenseDate = text(body.expenseDate) ?? existing?.expense_date ?? today();
  const amount = number(body.amount);
  const check = new Checker();
  check.required('category', category, 'Choose a category');
  check.oneOf('category', category, EXPENSE_CATEGORIES);
  check.date('expenseDate', expenseDate);
  check.int('amount', body.amount);
  check.throwIfAny();
  return {
    expenseDate,
    category,
    description: text(body.description),
    amount,
    hasBill: Boolean(body.hasBill),
    notes: text(body.notes),
  };
}

export function listExpenses(periodValue = null) {
  const value = mustBePeriod(periodValue);
  const rows = expenses.listAll().map(expenseDto);
  const monthRows = rows.filter((row) => String(row.expenseDate).startsWith(value));
  return {
    period: value,
    periodLabel: periodLabel(value),
    expenses: monthRows,
    categories: EXPENSE_CATEGORIES,
    total: monthRows.reduce((sum, row) => sum + row.amount, 0),
  };
}

export function createExpense(body) {
  const data = readExpense(body);
  const id = newId();
  expenses.insertExpense({ id, ...data });
  return { expense: expenseDto(expenses.findById(id)) };
}

export function updateExpense(id, body) {
  const existing = expenses.findById(id);
  if (!existing) throw notFound('Expense not found');
  const data = readExpense(body, existing);
  const patch = {};
  for (const key of Object.keys(data)) if (body[key] !== undefined) patch[key] = data[key];
  if (body.hasBill !== undefined) patch.hasBill = Boolean(body.hasBill);
  expenses.updateExpense(id, patch);
  return { expense: expenseDto(expenses.findById(id)) };
}

export function deleteExpense(id) {
  if (!expenses.findById(id)) throw notFound('Expense not found');
  expenses.removeExpense(id);
  return { deleted: true };
}

/* ------------------------------------------------------------------ */
/* Water bills                                                      */
/* ------------------------------------------------------------------ */

function readWaterBill(body, existing = null) {
  const month = text(body.month) ?? existing?.month ?? currentPeriod();
  const status = text(body.status) ?? existing?.status ?? 'Pending';
  const check = new Checker();
  check.period('month', month);
  check.int('units', body.units);
  check.int('amount', body.amount);
  check.date('dueDate', body.dueDate);
  check.oneOf('status', status, WATER_BILL_STATUS);
  check.throwIfAny();
  return {
    month,
    units: number(body.units),
    amount: number(body.amount),
    dueDate: text(body.dueDate),
    status,
  };
}

export function listWaterBills() {
  const rows = waterBills.listAll().map(waterBillDto);
  return {
    waterBills: rows,
    statuses: WATER_BILL_STATUS,
    total: rows.reduce((sum, row) => sum + row.amount, 0),
    pending: rows.filter((row) => row.status === 'Pending').reduce((sum, row) => sum + row.amount, 0),
  };
}

export function createWaterBill(body) {
  const data = readWaterBill(body);
  const id = newId();
  waterBills.insertWaterBill({ id, ...data });
  return { waterBill: waterBillDto(waterBills.findById(id)) };
}

export function updateWaterBill(id, body) {
  const existing = waterBills.findById(id);
  if (!existing) throw notFound('Water bill not found');
  const data = readWaterBill(body, existing);
  const patch = {};
  for (const key of Object.keys(data)) if (body[key] !== undefined) patch[key] = data[key];
  waterBills.updateWaterBill(id, patch);
  return { waterBill: waterBillDto(waterBills.findById(id)) };
}

export function deleteWaterBill(id) {
  if (!waterBills.findById(id)) throw notFound('Water bill not found');
  waterBills.removeWaterBill(id);
  return { deleted: true };
}

/* ------------------------------------------------------------------ */
/* Parking slots                                                    */
/* ------------------------------------------------------------------ */

function readParking(body, existing = null) {
  const slotNumber = text(body.slotNumber) ?? existing?.slot_number ?? null;
  const check = new Checker();
  check.required('slotNumber', slotNumber, 'Slot number is required');
  check.int('monthlyCharge', body.monthlyCharge);
  check.date('allocatedDate', body.allocatedDate);
  if (slotNumber && parking.findBySlot(slotNumber) && parking.findBySlot(slotNumber).id !== existing?.id) {
    check.fields.slotNumber = 'This slot already exists';
  }
  check.throwIfAny();
  return {
    slotNumber,
    location: text(body.location),
    vehicleNumber: text(body.vehicleNumber),
    ownerName: text(body.ownerName),
    flatNumber: text(body.flatNumber),
    monthlyCharge: number(body.monthlyCharge),
    allocatedDate: text(body.allocatedDate),
  };
}

export function listParking() {
  const rows = parking.listAll().map(parkingDto);
  return {
    parking: rows,
    slots: rows,
    allocated: rows.filter((row) => row.vehicleNumber || row.ownerName).length,
    free: rows.filter((row) => !row.vehicleNumber && !row.ownerName).length,
    monthlyTotal: rows.reduce((sum, row) => sum + row.monthlyCharge, 0),
  };
}

export function createParking(body) {
  const data = readParking(body);
  const id = newId();
  parking.insertParking({ id, ...data });
  return { parking: parkingDto(parking.findById(id)) };
}

export function updateParking(id, body) {
  const existing = parking.findById(id);
  if (!existing) throw notFound('Parking slot not found');
  const data = readParking(body, existing);
  const patch = {};
  for (const key of Object.keys(data)) if (body[key] !== undefined) patch[key] = data[key];
  parking.updateParking(id, patch);
  return { parking: parkingDto(parking.findById(id)) };
}

export function deleteParking(id) {
  if (!parking.findById(id)) throw notFound('Parking slot not found');
  parking.removeParking(id);
  return { deleted: true };
}

/* ------------------------------------------------------------------ */
/* Vendors / suppliers                                                */
/* ------------------------------------------------------------------ */

function readVendor(body, existing = null) {
  const name = text(body.name) ?? existing?.name ?? null;
  const check = new Checker();
  check.required('name', name, 'Name is required');
  check.phone('phone', body.phone);
  check.int('contractAmount', body.contractAmount);
  check.date('contractStart', body.contractStart);
  check.date('contractEnd', body.contractEnd);
  check.throwIfAny();
  return {
    name,
    category: text(body.category),
    phone: text(body.phone),
    contractAmount: number(body.contractAmount),
    contractStart: text(body.contractStart),
    contractEnd: text(body.contractEnd),
    description: text(body.description),
    isActive: body.isActive === undefined ? true : Boolean(body.isActive),
  };
}

export function listVendors() {
  const rows = vendors.listAll().map(vendorDto);
  return {
    vendors: rows,
    active: rows.filter((row) => row.isActive).length,
    contractValue: rows.filter((row) => row.isActive).reduce((sum, row) => sum + row.contractAmount, 0),
  };
}

export function createVendor(body) {
  const data = readVendor(body);
  const id = newId();
  vendors.insertVendor({ id, ...data });
  return { vendor: vendorDto(vendors.findById(id)) };
}

export function updateVendor(id, body) {
  const existing = vendors.findById(id);
  if (!existing) throw notFound('Vendor not found');
  const data = readVendor(body, existing);
  const patch = {};
  for (const key of Object.keys(data)) if (body[key] !== undefined) patch[key] = data[key];
  if (body.isActive !== undefined) patch.isActive = data.isActive ? 1 : 0;
  vendors.updateVendor(id, patch);
  return { vendor: vendorDto(vendors.findById(id)) };
}

export function deleteVendor(id) {
  if (!vendors.findById(id)) throw notFound('Vendor not found');
  vendors.removeVendor(id);
  return { deleted: true };
}

/* ------------------------------------------------------------------ */
/* Reports                                                             */
/* ------------------------------------------------------------------ */

export function report(year, periodValue = null) {
  const value = Number(year) || new Date().getFullYear();
  const period = mustBePeriod(periodValue);
  const rows = rent.listByYear(value);
  const names = ['January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'];

  const months = names.map((label, index) => {
    const p = `${value}-${String(index + 1).padStart(2, '0')}`;
    const monthRows = rows.filter((row) => row.period === p);
    return {
      period: p,
      label,
      total: monthRows.length,
      paidCount: monthRows.filter((row) => row.status === 'Paid').length,
      collected: monthRows.filter((row) => row.status === 'Paid').reduce((sum, row) => sum + row.amount, 0),
      pending: monthRows.filter((row) => row.status !== 'Paid').reduce((sum, row) => sum + row.amount, 0),
    };
  });

  const tankerRows = tankers.listAll().filter((row) => String(row.entry_date).startsWith(String(value)));
  const stat = flats.countByStatus() ?? {};

  const flatRows = flats.listAll();
  const monthPaymentRows = rent.listByPeriod(period);
  const monthExpenseRows = expenses.listAll().filter((row) => String(row.expense_date).startsWith(period));
  const byCategory = (cats) => monthExpenseRows.filter((row) => cats.includes(row.category)).reduce((s, r) => s + r.amount, 0);
  const tankerMonth = tankers.listAll().filter((row) => String(row.entry_date).startsWith(period));
  const waterBillMonth = waterBills.listAll().filter((row) => row.month === period);
  const staffSalary = staff.listAll().filter((r) => r.is_active).reduce((s, r) => s + (r.monthly_salary || 0), 0);
  const expenseLines = {
    staffSalary,
    water: waterBillMonth.reduce((s, r) => s + r.amount, 0) + tankerMonth.reduce((s, r) => s + r.amount, 0),
    electricity: byCategory(['Electricity']),
    maintenance: byCategory(['Maintenance', 'Repairs', 'Lift']),
    cleaning: byCategory(['Cleaning']),
    other: byCategory(['Water', 'Security', 'Parking', 'Other']),
  };
  const totalExpense = Object.values(expenseLines).reduce((s, v) => s + v, 0);
  const rentBilled = monthPaymentRows.reduce((s, r) => s + r.amount, 0);
  const rentCollected = monthPaymentRows.filter((r) => r.status === 'Paid').reduce((s, r) => s + r.amount, 0);
  const depositNew = flatRows.filter((f) => String(f.check_in_date || '').startsWith(period)).reduce((s, f) => s + (f.security_deposit || 0), 0);
  const overdueRows = rent.listByPeriod(period).filter((r) => r.status !== 'Paid');
  const tankerPending = tankerMonth.filter((r) => r.payment_status === 'Pending').reduce((s, r) => s + r.amount, 0);

  return {
    year: value,
    period,
    periodLabel: periodLabel(period),
    months,
    rent: {
      collected: months.reduce((sum, month) => sum + month.collected, 0),
      pending: months.reduce((sum, month) => sum + month.pending, 0),
    },
    income: { rentBilled, rentCollected, securityDepositNew: depositNew, totalIncome: rentCollected + depositNew },
    expenses: { ...expenseLines, totalExpense },
    netBalance: rentCollected + depositNew - totalExpense,
    pendingAlert: { overdueRent: overdueRows.reduce((s, r) => s + r.amount, 0), waterTankerPending: tankerPending, staffSalaryPending: 0 },
    tankers: {
      count: tankerRows.length,
      amount: tankerRows.reduce((sum, row) => sum + row.amount, 0),
    },
    occupancy: {
      total: stat.total ?? 0,
      occupied: stat.occupied ?? 0,
      vacant: stat.vacant ?? 0,
    },
    complaints: complaints.countByStatus() ?? { total: 0, open: 0, inProgress: 0, closed: 0 },
  };
}

/** Options the panel needs to fill its forms. */
export function options() {
  return {
    flats: flats.listAll().map((row) => ({
      flatNumber: row.flat_number,
      flatType: row.flat_type,
      status: row.status,
      monthlyRent: row.monthly_rent,
      tenantName: row.tenant_name,
    })),
    flatTypes: FLAT_TYPES,
    flatStatus: FLAT_STATUS,
    staffRoles: STAFF_ROLES,
    employmentTypes: EMPLOYMENT_TYPES,
    priorities: PRIORITIES,
    complaintStatus: COMPLAINT_STATUS,
    payMethods: PAY_METHODS,
    peopleStatus: PEOPLE_STATUS,
    expenseCategories: EXPENSE_CATEGORIES,
    waterBillStatus: WATER_BILL_STATUS,
    userRoles: USER_ROLES.map((role) => ({ value: role, label: ROLE_LABELS[role] })),
    roleLabels: ROLE_LABELS,
    period: currentPeriod(),
  };
}

/* ------------------------------------------------------------------ */
/* Users & Access                                                      */
/* ------------------------------------------------------------------ */

export function listUsers() {
  const rows = users.listAll().map(userDto);
  const pending = users.listPending().map(userDto);
  return {
    users: rows,
    pending,
    pendingCount: pending.length,
    stats: {
      admins: rows.filter((r) => r.role === 'admin').length,
      staffLogins: rows.filter((r) => r.role === 'caretaker').length,
      tenantLogins: rows.filter((r) => r.role === 'tenant').length,
      blocked: rows.filter((r) => r.status === 'Blocked').length,
      pending: pending.length,
    },
  };
}

function normalizeRole(body, existing = null) {
  const raw = text(body.role) || existing?.role || 'tenant';
  if (!USER_ROLES.includes(raw)) throw badRequest('Choose a valid role');
  return raw;
}

export function createUser(body) {
  const fullName = text(body.fullName);
  const email = text(body.email);
  const password = String(body.password ?? '');
  const role = normalizeRole(body);
  const status = text(body.status) ?? 'Active';
  const flatNumber = role === 'tenant' ? text(body.flatNumber) : null;
  const staffRole = role === 'caretaker' ? text(body.staffRole) ?? text(body.work) : null;

  const check = new Checker();
  check.required('fullName', fullName, 'Name is required');
  check.email('email', email);
  check.password('password', password);
  check.phone('phone', body.phone);
  check.oneOf('status', status, PEOPLE_STATUS);
  if (email && users.emailTaken(email)) check.fields.email = 'This email already has a login';
  if (flatNumber && !flats.findByNumber(flatNumber)) check.fields.flatNumber = 'Choose a flat from the list';
  check.throwIfAny();

  const id = newId();
  users.insertUser({
    id, fullName, email, phone: text(body.phone), role, flatNumber, staffRole,
    address: text(body.address), aadharNumber: text(body.aadharNumber),
    emergencyContact: text(body.emergencyContact), members: text(body.members),
    notes: text(body.notes), status, passwordHash: hashPassword(password),
  });

  if (role === 'tenant' && flatNumber) {
    flats.updateFlat(flats.findByNumber(flatNumber).id, {
      tenantName: fullName, phone: text(body.phone), status: status === 'Active' ? 'Active' : 'Pending',
      checkInDate: text(body.checkInDate) ?? flats.findByNumber(flatNumber).check_in_date,
      leaseEndDate: text(body.leaseEndDate) ?? flats.findByNumber(flatNumber).lease_end_date,
    });
  }
  if (role === 'caretaker') {
    linkStaffLogin(id, body);
  }
  return { user: userDto(users.findById(id)) };
}

function linkStaffLogin(userId, body) {
  const existing = staff.findByUserId(userId);
  const name = text(body.fullName) ?? existing?.name;
  const role = text(body.staffRole) ?? existing?.role ?? 'Other';
  if (existing) {
    staff.updateStaff(existing.id, { name, phone: text(body.phone) ?? existing.phone, role });
  } else if (name) {
    staff.insertStaff({ id: newId(), name, role, phone: text(body.phone), userId });
  }
}

export function updateUserAccess(id, body, actorId) {
  const existing = users.findById(id);
  if (!existing) throw notFound('Login not found');
  const email = text(body.email) ?? existing.email;
  if (users.emailTaken(email, id)) {
    throw badRequest('Please check the highlighted fields', { fields: { email: 'This email already has a login' } });
  }
  const role = normalizeRole(body, existing);
  const status = text(body.status) ?? existing.status;
  const nextFlat = role === 'tenant' ? text(body.flatNumber) ?? existing.flat_number : null;
  const staffRole = role === 'caretaker' ? text(body.staffRole) ?? existing.staff_role : existing.staff_role;
  if (existing.role === 'admin' && role !== 'admin' && users.countByRole('admin') <= 1) throw badRequest('The last admin cannot be changed');
  if (id === actorId && status !== 'Active') throw badRequest('You cannot block your own admin login');

  const check = new Checker();
  check.phone('phone', body.phone);
  check.oneOf('status', status, PEOPLE_STATUS);
  if (nextFlat && !flats.findByNumber(nextFlat)) check.fields.flatNumber = 'Choose a flat from the list';
  check.throwIfAny();

  const patch = {};
  for (const key of ['fullName', 'phone', 'address', 'aadharNumber', 'emergencyContact', 'members', 'notes']) {
    if (body[key] !== undefined) patch[key] = text(body[key]);
  }
  if (body.email !== undefined) patch.email = String(email).trim().toLowerCase();
  patch.role = role;
  patch.flatNumber = nextFlat;
  patch.staffRole = staffRole;
  if (body.status !== undefined) { patch.status = status; patch.isActive = status === 'Active' ? 1 : 0; }
  if (body.password) {
    if (String(body.password).length < 8) throw badRequest('Please check the highlighted fields', { fields: { password: 'Use at least 8 characters' } });
    patch.passwordHash = hashPassword(String(body.password));
  }
  users.updateUser(id, patch);

  if (role === 'tenant' && nextFlat && nextFlat !== existing.flat_number) {
    if (existing.flat_number) unlinkFlat(existing.flat_number);
    flats.updateFlat(flats.findByNumber(nextFlat).id, { tenantName: users.findById(id).full_name, phone: users.findById(id).phone, status: status === 'Active' ? 'Active' : 'Pending', checkInDate: text(body.checkInDate) ?? flats.findByNumber(nextFlat).check_in_date, leaseEndDate: text(body.leaseEndDate) ?? flats.findByNumber(nextFlat).lease_end_date });
  } else if (role === 'tenant' && nextFlat && (text(body.checkInDate) || text(body.leaseEndDate))) {
    // Same flat, new check-in date. Save it, so the member app
    // countdown starts from the new date.
    flats.updateFlat(flats.findByNumber(nextFlat).id, { checkInDate: text(body.checkInDate), leaseEndDate: text(body.leaseEndDate) });
  }
  if (role === 'tenant' && !nextFlat && existing.flat_number) unlinkFlat(existing.flat_number);
  if (role === 'caretaker') linkStaffLogin(id, users.findById(id) ? { fullName: users.findById(id).full_name, phone: users.findById(id).phone, staffRole } : body);
  return { user: userDto(users.findById(id)) };
}

export function toggleUserStatus(id, actorId) {
  const target = mustBeAdminSelfProtected(id, actorId);
  const next = target.status === 'Active' ? 'Blocked' : 'Active';
  users.setStatus(id, next);
  return { user: userDto(users.findById(id)) };
}

export function approveUser(id) {
  const target = users.findById(id);
  if (!target) throw notFound('Login not found');
  if (target.status !== 'Pending') throw badRequest('This request is not waiting for approval');

  users.setStatus(id, 'Active');
  if (target.role === 'tenant' && target.flat_number) {
    const flat = flats.findByNumber(target.flat_number);
    if (flat) {
      flats.updateFlat(flat.id, {
        tenantName: target.full_name,
        phone: target.phone,
        emergencyContact: target.emergency_contact,
        members: target.members,
        status: 'Active',
      });
    }
  }
  return { user: userDto(users.findById(id)) };
}

export function rejectUser(id) {
  const target = users.findById(id);
  if (!target) throw notFound('Login not found');
  if (target.status !== 'Pending') throw badRequest('This request is not waiting for approval');

  // A pending flat member created in the panel already wrote their name on
  // the flat. Clear it, but only when the flat still belongs to this request.
  // A self-registration on an occupied flat must not touch the real tenant.
  if (target.role === 'tenant' && target.flat_number) {
    const flat = flats.findByNumber(target.flat_number);
    if (flat && flat.tenant_name === target.full_name) unlinkFlat(target.flat_number);
  }
  if (target.role === 'caretaker') {
    const s = staff.findByUserId(id);
    if (s) staff.updateStaff(s.id, { userId: null });
  }

  users.removeUser(id);
  return { deleted: true };
}

export function deleteUserAccess(id, actorId) {
  const target = mustBeAdminSelfProtected(id, actorId);
  if (target.role === 'tenant' && target.flat_number) unlinkFlat(target.flat_number);
  if (target.role === 'caretaker') {
    const s = staff.findByUserId(id);
    if (s) staff.updateStaff(s.id, { userId: null });
  }
  users.removeUser(id);
  return { deleted: true };
}
