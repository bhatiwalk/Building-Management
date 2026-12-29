import { config } from '../../config.js';
import { currentPeriod, periodLabel } from '../../utils/id.js';
import { findByNumber } from '../../models/flat.model.js';
import { findPeriod, listByFlat as listRentByFlat, updateRent } from '../../models/rent.model.js';
import { paymentQrForFlat } from '../../utils/paymentQr.js';
import * as leaving from '../../models/leaving.model.js';
import { listByFlat, countOpenByFlat } from '../../models/complaint.model.js';
import { listAll as listNotices } from '../../models/notice.model.js';
import { insertComplaint } from '../../models/complaint.model.js';
import { newId } from '../../utils/id.js';
import { badRequest, notFound } from '../../http/respond.js';
import { dueDateForPeriod, rentCycle, withCycle } from '../../utils/rentCycle.js';
import { rentDto } from '../shared/people.js';
import { notifyRoles } from '../notifications/notifications.service.js';

const CATEGORIES = ['Plumbing', 'Electrical', 'Lift', 'Parking', 'Noise', 'Internet', 'Other'];
const PRIORITIES = ['Low', 'Medium', 'High'];

/** A tenant login must have a flat. Every read is limited to that flat. */
function flatOf(user) {
  if (!user.flat_number) {
    throw notFound('No flat is linked to this login. Please ask the building owner.');
  }
  const flat = findByNumber(user.flat_number);
  if (!flat) {
    throw notFound('The flat for this login was not found. Please ask the building owner.');
  }
  return flat;
}

function toFlatDto(row) {
  return {
    flatNumber: row.flat_number,
    flatType: row.flat_type,
    tenantName: row.tenant_name,
    phone: row.phone,
    emergencyContact: row.emergency_contact,
    monthlyRent: row.monthly_rent,
    securityDeposit: row.security_deposit,
    checkInDate: row.check_in_date,
    leaseEndDate: row.lease_end_date,
    members: row.members,
    status: row.status,
    paymentQrSlot: row.payment_qr_slot ?? null,
    paymentQrEffectiveSlot: paymentQrForFlat(row).slot,
  };
}

function toRentDto(row, flat) {
  const dto = rentDto(row, { checkInDate: flat?.check_in_date, dueDate: flat?.due_date });
  const qr = paymentQrForFlat(flat);
  const paymentQrUrl = qr.url;
  return {
    period: row.period,
    month: periodLabel(row.period),
    amount: row.amount,
    status: dto.status,
    rawStatus: dto.rawStatus,
    method: row.method,
    paidDate: row.paid_date,
    receiptNo: row.receipt_no,
    screenshotUrl: row.screenshot_url ?? null,
    submittedAt: row.submitted_at ?? null,
    paymentQrUrl,
    paymentQrSlot: qr.slot,
    paymentQrLabel: `QR ${qr.slot}`,
    paymentMethods: ['UPI'],
    cycleStart: dto.cycleStart,
    cycleEnd: dto.cycleEnd,
    dueDate: dto.dueDate,
    dueAt: dto.dueAt,
    hasDueDate: dto.hasDueDate,
    daysLeft: dto.daysLeft,
    daysOverdue: dto.daysOverdue,
    isOverdue: dto.isOverdue,
  };
}

function cycleFor(flat) {
  return rentCycle(flat.check_in_date, new Date(), flat.due_date);
}

/**
 * Rent bills the member must see in the app.
 *
 * A bill from before the check-in month is not shown. Example:
 * check-in 10 Nov 2026, so a January 2026 bill is not shown.
 * A bill of a later month is not shown. Example: on 09 Dec 2026
 * the member sees only the December 2026 bill (the current month),
 * not the November 2026 bill.
 */
function visibleRentRows(rows, flat) {
  const checkIn = flat.check_in_date ? String(flat.check_in_date).slice(0, 10) : null;
  const checkInPeriod = checkIn ? checkIn.slice(0, 7) : null;
  const today = new Date().toISOString().slice(0, 10);
  return rows.filter((row) => {
    if (checkInPeriod && row.period < checkInPeriod) return false;
    if (row.period > currentPeriod()) return false;
    const info = dueDateForPeriod(checkIn, row.period, new Date(), flat.due_date);
    if (info?.cycleStart && info.cycleStart > today && row.period !== currentPeriod()) return false;
    return true;
  });
}

export function getProfile(user) {
  const flat = flatOf(user);
  return {
    tenant: {
      name: user.full_name,
      email: user.email,
      phone: user.phone,
    },
    flat: toFlatDto(flat),
    leaving: toLeavingDto(leaving.findLatestByFlat(flat.flat_number)),
  };
}

function toLeavingDto(row) {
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

/**
 * The member asks to leave the flat. The office checks the request
 * in the admin panel. This sets no flat status by itself.
 */
export function submitLeaving(user, body) {
  const flat = flatOf(user);
  const leavingDate = String(body.leavingDate ?? '').trim();
  const reason = String(body.reason ?? '').trim();
  const phone = String(body.phone ?? '').trim() || user.phone || flat.phone || '';
  const fields = {};
  if (!/^\d{4}-\d{2}-\d{2}$/.test(leavingDate)) fields.leavingDate = 'Choose your leaving date';
  if (reason.length < 3) fields.reason = 'Write a short reason';
  if (Object.keys(fields).length > 0) {
    throw badRequest('Please check the highlighted fields', { fields });
  }
  const pending = leaving.findPendingByFlat(flat.flat_number);
  if (pending) {
    leaving.updateLeaving(pending.id, { leavingDate, reason, phone: phone || null });
    return { leaving: toLeavingDto(leaving.findById(pending.id)) };
  }
  const id = newId();
  leaving.insertLeaving({
    id,
    flatNumber: flat.flat_number,
    tenantName: user.full_name,
    userId: user.id,
    leavingDate,
    reason,
    phone: phone || null,
    status: 'Pending',
  });
  notifyRoles(['admin', 'owner'], {
    type: 'leaving_submitted',
    title: 'New leaving request',
    body: `Flat ${flat.flat_number} · leaving ${leavingDate}`,
  });
  return { leaving: toLeavingDto(leaving.findById(id)) };
}

export function cancelLeaving(user) {
  const flat = flatOf(user);
  const pending = leaving.findPendingByFlat(flat.flat_number);
  if (!pending) throw notFound('No pending leaving request');
  leaving.updateLeaving(pending.id, { status: 'Rejected' });
  return { leaving: toLeavingDto(leaving.findById(pending.id)) };
}

/**
 * One line for the member. Past due date: overdue text. Before due
 * date: days left text. Paid rent: null. The app shows this line as
 * a notice. This is the due and overdue notice for the member.
 */
function rentNotice(rent) {
  if (!rent || rent.status === 'Paid') return null;

  // The member already sent the payment proof. It waits for the office.
  if (rent.submittedAt) {
    return {
      type: 'submitted',
      title: 'Payment submitted',
      text: 'Your payment screenshot is waiting for the building office to approve it. Rent will show as collected after approval.',
      amount: rent.amount,
      dueDate: rent.dueDate ?? null,
    };
  }

  if (!rent.dueDate) {
    return {
      type: 'due',
      title: 'Rent pending',
      text: `Your rent of ${rent.amount} is pending. The rent due date is not set.`,
      amount: rent.amount,
      dueDate: null,
      daysLeft: null,
    };
  }

  if (rent.status === 'Overdue') {
    return {
      type: 'overdue',
      title: 'Rent overdue',
      text: `Your rent of ${rent.amount} is overdue by ${rent.daysOverdue ?? 0} day(s). It was due on ${rent.dueDate}. Please pay now.`,
      amount: rent.amount,
      dueDate: rent.dueDate,
      daysOverdue: rent.daysOverdue ?? 0,
    };
  }

  // The day count shows only when 5 or fewer days are left.
  const left = rent.daysLeft ?? 0;
  const leftText = left <= 0 ? ' Due today.' : left <= 5 ? ` ${left} day(s) left.` : '';

  return {
    type: 'due',
    title: 'Rent due soon',
    text: `Your rent of ${rent.amount} is due on ${rent.dueDate}.${leftText} Please pay before the due date.`,
    amount: rent.amount,
    dueDate: rent.dueDate,
    daysLeft: rent.daysLeft ?? 0,
  };
}

export function getSummary(user) {
  const flat = flatOf(user);
  const cycle = cycleFor(flat);
  // Home shows only the new (current) month's bill. As soon as a new
  // month starts, that month's bill is the one shown here. Last
  // month's bill is never shown on Home (older bills stay in the
  // Rent history list only).
  const billPeriod = currentPeriod();
  const period = billPeriod;
  const rent = findPeriod(flat.flat_number, billPeriod);
  const info = dueDateForPeriod(flat.check_in_date, billPeriod, new Date(), flat.due_date);

  const flatQr = paymentQrForFlat(flat);
  const currentRent = rent ? toRentDto(rent, flat) : {
    period,
    month: periodLabel(period),
    amount: flat.monthly_rent,
    status: info?.isOverdue ? 'Overdue' : 'Pending',
    rawStatus: 'Pending',
    method: null,
    paidDate: null,
    receiptNo: null,
    screenshotUrl: null,
    submittedAt: null,
    paymentQrUrl: flatQr.url,
    paymentQrSlot: flatQr.slot,
    paymentQrLabel: `QR ${flatQr.slot}`,
    paymentMethods: ['UPI'],
    cycleStart: info?.cycleStart ?? cycle?.cycleStart ?? null,
    cycleEnd: info?.cycleEnd ?? cycle?.cycleEnd ?? null,
    dueDate: info?.dueDate ?? cycle?.dueDate ?? null,
    dueAt: info?.dueAt ?? cycle?.dueAt ?? null,
    hasDueDate: Boolean(info?.hasDueDate ?? cycle?.hasDueDate),
    daysLeft: info?.daysLeft ?? cycle?.daysLeft ?? null,
    daysOverdue: info?.daysOverdue ?? cycle?.daysOverdue ?? null,
    isOverdue: Boolean(info?.isOverdue ?? cycle?.isOverdue),
  };

  // Unpaid bills from before this month are added on top of this
  // month's bill on Home. The old bills themselves stay in the Rent
  // history list; here the member sees them added to the new month
  // total. A bill whose screenshot is already submitted (waiting
  // for approval) is not added again.
  const previousUnpaid = visibleRentRows(listRentByFlat(flat.flat_number), flat)
    .filter((row) => row.period < billPeriod && row.status !== 'Paid' && !row.submitted_at)
    .sort((a, b) => a.period.localeCompare(b.period))
    .map((row) => {
      const dto = toRentDto(row, flat);
      return {
        period: dto.period,
        month: dto.month,
        amount: dto.amount,
        status: dto.status,
        dueDate: dto.dueDate,
      };
    });
  const previousUnpaidTotal = previousUnpaid.reduce((sum, row) => sum + row.amount, 0);
  const totalDueAmount = (currentRent.status === 'Paid' ? 0 : currentRent.amount) + previousUnpaidTotal;

  const rentNoticeObj = rentNotice(currentRent);
  // The home title uses the shown bill. Example: the December 2026
  // bill is shown, so the title is December 2026. not November 2026.
  const shownPeriod = currentRent.period ?? period;
  const rentCycleObj = rentNoticeObj?.type === 'overdue' && currentRent.dueDate ? {
    ...(cycle ?? {}),
    checkInDate: flat.check_in_date ?? cycle?.checkInDate ?? null,
    cycleStart: currentRent.cycleStart ?? cycle?.cycleStart ?? null,
    cycleEnd: currentRent.dueDate,
    dueDate: currentRent.dueDate,
    dueAt: currentRent.dueAt ?? cycle?.dueAt ?? null,
    hasDueDate: true,
    daysLeft: 0,
    daysOverdue: currentRent.daysOverdue ?? 0,
    isOverdue: true,
    period: shownPeriod,
  } : {
    ...(cycle ?? {}),
    checkInDate: flat.check_in_date ?? cycle?.checkInDate ?? null,
    cycleStart: currentRent.cycleStart ?? cycle?.cycleStart ?? null,
    cycleEnd: currentRent.dueDate ?? cycle?.cycleEnd ?? null,
    dueDate: currentRent.dueDate ?? cycle?.dueDate ?? null,
    dueAt: currentRent.dueAt ?? cycle?.dueAt ?? null,
    hasDueDate: Boolean(currentRent.dueDate ?? cycle?.hasDueDate),
    daysLeft: currentRent.daysLeft ?? cycle?.daysLeft ?? null,
    daysOverdue: currentRent.daysOverdue ?? cycle?.daysOverdue ?? null,
    isOverdue: Boolean(currentRent.isOverdue),
    period: shownPeriod,
  };

  return {
    tenant: {
      name: user.full_name,
      email: user.email,
      phone: user.phone,
    },
    flat: toFlatDto(flat),
    rentCycle: rentCycleObj,
    currentPeriod: shownPeriod,
    currentPeriodLabel: periodLabel(shownPeriod),
    paymentQrUrl: flatQr.url,
    paymentQrSlot: flatQr.slot,
    paymentQrLabel: `QR ${flatQr.slot}`,
    paymentMethods: ['UPI'],
    currentRent,
    previousUnpaid,
    previousUnpaidTotal,
    totalDueAmount,
    overdueReminder: currentRent.status === 'Overdue' ? {
      dueDate: currentRent.dueDate,
      dueAt: currentRent.dueAt,
      daysOverdue: currentRent.daysOverdue,
      amount: currentRent.amount,
      text: `Rent is overdue by ${currentRent.daysOverdue} day(s). Please pay ${currentRent.amount} now.`,
    } : null,
    noticesCount: listNotices().length,
    rentNotice: rentNoticeObj,
    openComplaints: countOpenByFlat(flat.flat_number),
    currency: 'INR',
    appName: 'Sadguru Building Management',
    supportPhone: config.supportPhone,
  };
}

export function getRentHistory(user, year) {
  const flat = flatOf(user);
  const rows = visibleRentRows(
    listRentByFlat(flat.flat_number).filter((row) => row.period.startsWith(`${Number(year)}-`)),
    flat,
  );
  const sums = rows.reduce(
    (acc, row) => {
      if (row.status === 'Paid') acc.paid += row.amount;
      else acc.pending += row.amount;
      return acc;
    },
    { paid: 0, pending: 0 },
  );

  const cycle = cycleFor(flat);
  return {
    year: Number(year),
    flatNumber: flat.flat_number,
    monthlyRent: flat.monthly_rent,
    securityDeposit: flat.security_deposit,
    checkInDate: flat.check_in_date,
    rentCycle: cycle,
    paid: sums.paid ?? 0,
    pending: sums.pending ?? 0,
    paymentQrUrl: paymentQrForFlat(flat).url,
    paymentQrSlot: paymentQrForFlat(flat).slot,
    paymentQrLabel: `QR ${paymentQrForFlat(flat).slot}`,
    paymentMethods: ['UPI'],
    payments: rows.map((row) => toRentDto(row, flat)),
  };
}

const PAY_METHODS = ['UPI'];

export function submitPayment(user, period, method, screenshotUrl) {
  const flat = flatOf(user);
  const wanted = String(period ?? '').trim();
  if (!/^\d{4}-\d{2}$/.test(wanted)) {
    throw badRequest('Choose a valid month', { fields: { period: 'Choose a valid month' } });
  }
  const chosen = String(method ?? '').trim();
  if (!PAY_METHODS.includes(chosen)) {
    throw badRequest('Choose UPI', { fields: { method: 'Choose UPI' } });
  }
  if (!screenshotUrl) {
    throw badRequest('Upload your payment screenshot', { fields: { screenshot: 'Upload your payment screenshot' } });
  }
  const row = findPeriod(flat.flat_number, wanted);
  if (!row) throw notFound('Rent bill not found for this month');
  if (row.status === 'Paid') throw badRequest('This rent is already paid');
  // The member has paid and uploaded the proof. The rent stays Pending
  // (or Overdue) until the admin checks the screenshot and approves it.
  // submittedAt is the "waiting for approval" marker.
  updateRent(row.id, {
    method: chosen,
    screenshotUrl,
    submittedAt: new Date().toISOString(),
  });
  notifyRoles(['admin', 'owner'], {
    type: 'rent_submitted',
    title: 'Payment screenshot submitted',
    body: `Flat ${flat.flat_number} submitted rent payment for ${wanted} (${chosen})`,
  });
  const updated = findPeriod(flat.flat_number, wanted);
  const qr = paymentQrForFlat(flat);
  return { payment: toRentDto(updated, flat), paymentQrUrl: qr.url, paymentQrSlot: qr.slot, paymentQrLabel: `QR ${qr.slot}` };
}

export function getNotices() {
  return {
    notices: listNotices().map((row) => ({
      id: row.id,
      title: row.title,
      content: row.content,
      isPinned: Boolean(row.is_pinned),
      date: row.created_at,
    })),
  };
}

export function getComplaints(user) {
  const flat = flatOf(user);
  return {
    flatNumber: flat.flat_number,
    complaints: listByFlat(flat.flat_number).map(toComplaintDto),
  };
}

export function createComplaint(user, body) {
  const flat = flatOf(user);

  const category = String(body.category ?? '').trim();
  const priority = String(body.priority ?? '').trim();
  const description = String(body.description ?? '').trim();

  const fields = {};
  if (!CATEGORIES.includes(category)) fields.category = 'Choose a category';
  if (!PRIORITIES.includes(priority)) fields.priority = 'Choose a priority';
  if (description.length < 5) fields.description = 'Write at least 5 characters';

  if (Object.keys(fields).length > 0) {
    throw badRequest('Please check the highlighted fields', { fields });
  }

  const id = newId();
  insertComplaint({
    id,
    flatNumber: flat.flat_number,
    tenantName: user.full_name,
    category,
    priority,
    description,
  });
  notifyRoles(['caretaker', 'owner', 'admin'], {
    type: 'complaint_created',
    title: 'New complaint',
    body: `Flat ${flat.flat_number} · ${category}: ${description.slice(0, 80)}`,
  });

  return {
    complaint: {
      id,
      category,
      priority,
      description,
      status: 'Open',
      createdAt: new Date().toISOString(),
    },
  };
}

function toComplaintDto(row) {
  return {
    id: row.id,
    category: row.category,
    priority: row.priority,
    description: row.description,
    status: row.status,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

export { toComplaintDto };
