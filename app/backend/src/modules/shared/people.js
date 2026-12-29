/** Turns database rows into the JSON the apps and the panel use. */
import { withCycle } from '../../utils/rentCycle.js';

export function personDto(row) {
  if (!row) return null;
  return {
    id: row.id,
    name: row.full_name,
    fullName: row.full_name,
    email: row.email,
    phone: row.phone,
    role: row.role,
    flatNumber: row.flat_number,
    staffRole: row.staff_role,
    address: row.address,
    aadharNumber: row.aadhar_number,
    joinDate: row.join_date,
    emergencyContact: row.emergency_contact,
    members: row.members,
    notes: row.notes,
    status: row.status ?? (row.is_active ? 'Active' : 'Blocked'),
    isActive: Boolean(row.is_active),
    createdAt: row.created_at,
  };
}

export function flatDto(row, extra = {}) {
  if (!row) return null;
  return {
    id: row.id,
    flatNumber: row.flat_number,
    flatType: row.flat_type,
    tenantName: row.tenant_name,
    phone: row.phone,
    aadharNumber: row.aadhar_number,
    emergencyContact: row.emergency_contact,
    monthlyRent: row.monthly_rent,
    securityDeposit: row.security_deposit,
    checkInDate: row.check_in_date,
    dueDate: row.due_date,
    paymentQrSlot: row.payment_qr_slot ?? null,
    leaseEndDate: row.lease_end_date,
    members: row.members,
    status: row.status,
    notes: row.notes,
    ...extra,
  };
}

export function rentDto(row, extra = {}) {
  if (!row) return null;
  const { checkInDate, dueDate, ...rest } = extra;
  const cycle = withCycle(row, checkInDate, new Date(), dueDate);
  return {
    id: row.id,
    flatNumber: row.flat_number,
    period: row.period,
    amount: row.amount,
    status: cycle?.effectiveStatus ?? row.status,
    rawStatus: row.status,
    method: row.method,
    paidDate: row.paid_date,
    txnId: row.txn_id,
    receiptNo: row.receipt_no,
    screenshotUrl: row.screenshot_url ?? null,
    submittedAt: row.submitted_at ?? null,
    notes: row.notes,
    cycleStart: cycle?.cycleStart ?? null,
    cycleEnd: cycle?.cycleEnd ?? null,
    dueDate: cycle?.dueDate ?? null,
    dueAt: cycle?.dueAt ?? null,
    hasDueDate: Boolean(cycle?.hasDueDate),
    daysLeft: cycle?.daysLeft ?? null,
    daysOverdue: cycle?.daysOverdue ?? null,
    isOverdue: Boolean(cycle?.isOverdue),
    ...rest,
  };
}

export function complaintDto(row) {
  if (!row) return null;
  return {
    id: row.id,
    flatNumber: row.flat_number,
    tenantName: row.tenant_name,
    category: row.category,
    priority: row.priority,
    description: row.description,
    status: row.status,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

export function noticeDto(row) {
  if (!row) return null;
  return {
    id: row.id,
    title: row.title,
    content: row.content,
    isPinned: Boolean(row.is_pinned),
    date: row.created_at,
  };
}

export function visitorDto(row) {
  if (!row) return null;
  return {
    id: row.id,
    name: row.name,
    phone: row.phone,
    vehicleNumber: row.vehicle_number,
    flatNumber: row.flat_number,
    purpose: row.purpose,
    staffName: row.staff_name,
    checkIn: row.check_in,
    checkOut: row.check_out,
    isInside: !row.check_out,
  };
}

export function tankerDto(row) {
  if (!row) return null;
  return {
    id: row.id,
    entryDate: row.entry_date,
    tankerSize: row.tanker_size,
    supplierName: row.supplier_name,
    driverName: row.driver_name,
    amount: row.amount,
    paymentStatus: row.payment_status,
    createdBy: row.created_by,
  };
}

export function staffDto(row, login = null) {
  if (!row) return null;
  return {
    id: row.id,
    name: row.name,
    role: row.role,
    phone: row.phone,
    aadharNumber: row.aadhar_number,
    monthlySalary: row.monthly_salary,
    employmentType: row.employment_type,
    joinDate: row.join_date,
    address: row.address,
    notes: row.notes,
    isActive: Boolean(row.is_active),
    loginId: row.user_id,
    loginEmail: login?.email ?? null,
  };
}

export function expenseDto(row) {
  if (!row) return null;
  return {
    id: row.id,
    expenseDate: row.expense_date,
    category: row.category,
    description: row.description,
    amount: row.amount,
    hasBill: Boolean(row.has_bill),
    notes: row.notes,
  };
}

export function waterBillDto(row) {
  if (!row) return null;
  return {
    id: row.id,
    month: row.month,
    units: row.units,
    amount: row.amount,
    dueDate: row.due_date,
    status: row.status,
  };
}

export function parkingDto(row) {
  if (!row) return null;
  return {
    id: row.id,
    slotNumber: row.slot_number,
    location: row.location,
    vehicleNumber: row.vehicle_number,
    ownerName: row.owner_name,
    flatNumber: row.flat_number,
    monthlyCharge: row.monthly_charge,
    allocatedDate: row.allocated_date,
  };
}

export function vendorDto(row) {
  if (!row) return null;
  return {
    id: row.id,
    name: row.name,
    category: row.category,
    phone: row.phone,
    contractAmount: row.contract_amount,
    contractStart: row.contract_start,
    contractEnd: row.contract_end,
    description: row.description,
    isActive: Boolean(row.is_active),
  };
}
