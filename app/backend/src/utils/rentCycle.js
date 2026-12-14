/**
 * Rent cycle for one flat.
 *
 * The check-in date starts the first rent month. The first month runs
 * from the check-in date to the end of that month. Every month after
 * that is the full calendar month.
 * The rent due date comes from the flat's own "Rent due date" in the
 * admin panel. Its day is used for every month.
 * No set date: there is no due date and no due day count.
 */

const DAY = 86400000;

function parseDate(value) {
  const text = String(value ?? '').slice(0, 10);
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(text);
  if (!match) return null;
  const date = new Date(Date.UTC(Number(match[1]), Number(match[2]) - 1, Number(match[3])));
  return Number.isNaN(date.getTime()) ? null : date;
}

const toText = (date) => date.toISOString().slice(0, 10);

function daysInMonth(year, monthIndex) {
  return new Date(Date.UTC(year, monthIndex + 1, 0)).getUTCDate();
}

/** The 1st day of a calendar month. */
function monthStart(year, monthIndex) {
  return new Date(Date.UTC(year, monthIndex, 1));
}

function sameMonth(a, year, monthIndex) {
  return a.getUTCFullYear() === year && a.getUTCMonth() === monthIndex;
}

/** Today on the server clock, as a UTC date with no time part. */
function todayDate(now) {
  return new Date(Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()));
}

/**
 * The rent due date inside one month. The admin can set a due date for
 * each flat; its day is used for every month.
 * No set date: null. The app then shows no due date.
 */
function dueInMonth(year, monthIndex, dueDate) {
  const due = parseDate(dueDate);
  if (!due) return null;
  const day = Math.min(due.getUTCDate(), daysInMonth(year, monthIndex));
  return new Date(Date.UTC(year, monthIndex, day));
}

function dayDiff(from, to) {
  const a = Date.UTC(from.getUTCFullYear(), from.getUTCMonth(), from.getUTCDate());
  const b = Date.UTC(to.getUTCFullYear(), to.getUTCMonth(), to.getUTCDate());
  return Math.round((b - a) / DAY);
}

/** Cycle fields for a month without a rent due date. */
function noDueCycle(startText, period) {
  return {
    cycleStart: startText,
    cycleEnd: null,
    dueDate: null,
    hasDueDate: false,
    period,
    daysLeft: null,
    daysOverdue: null,
    isOverdue: false,
    dueAt: null,
  };
}

/**
 * Cycle info for a check-in date at a given moment.
 * Returns null when there is no usable check-in date.
 */
export function rentCycle(checkInDate, now = new Date(), dueDate = null) {
  const checkIn = parseDate(checkInDate);
  if (!checkIn) return null;

  const today = todayDate(now);
  // Before the check-in date the first month is the check-in month.
  // In the check-in month the month starts on the check-in date.
  // Every later month starts on the 1st.
  const year = today.getUTCFullYear();
  const monthIndex = today.getUTCMonth();
  const cycleStart = today < checkIn || sameMonth(checkIn, year, monthIndex)
    ? checkIn
    : monthStart(year, monthIndex);
  const due = dueInMonth(cycleStart.getUTCFullYear(), cycleStart.getUTCMonth(), dueDate);
  const startText = toText(cycleStart);
  const period = startText.slice(0, 7);
  if (!due) return noDueCycle(startText, period);

  const daysLeft = dayDiff(today, due);
  const isOverdue = daysLeft < 0;

  return {
    checkInDate: toText(checkIn),
    cycleStart: startText,
    cycleEnd: toText(due),
    dueDate: toText(due),
    hasDueDate: true,
    period,
    daysLeft: isOverdue ? 0 : daysLeft,
    daysOverdue: isOverdue ? -daysLeft : 0,
    isOverdue,
    // Exact moment the due date ends, for a live countdown in the app.
    dueAt: `${toText(due)}T23:59:59`,
  };
}

/**
 * Due date for one stored bill period (YYYY-MM) of a flat.
 * The first month starts on the check-in date. Every later month
 * starts on the 1st. No set rent due date: no due date.
 */
export function dueDateForPeriod(checkInDate, period, now = new Date(), dueDate = null) {
  const match = /^(\d{4})-(\d{2})$/.exec(String(period ?? ''));
  if (!match) return null;

  const year = Number(match[1]);
  const monthIndex = Number(match[2]) - 1;
  if (monthIndex < 0 || monthIndex > 11) return null;
  const checkIn = parseDate(checkInDate);

  const periodStart = monthStart(year, monthIndex);
  const cycleStart = checkIn && sameMonth(checkIn, year, monthIndex) ? checkIn : periodStart;
  const due = dueInMonth(year, monthIndex, dueDate);
  return cycleInfo(due ? toText(due) : null, toText(cycleStart), period, now, periodStart);
}

function cycleInfo(dueText, startText, period, now, periodStart) {
  const label = periodStart ? toText(periodStart).slice(0, 7) : period;
  if (!dueText) return noDueCycle(startText, label);

  const due = parseDate(dueText);
  const today = todayDate(now);
  const daysLeft = dayDiff(today, due);
  const isOverdue = daysLeft < 0;

  return {
    cycleStart: startText,
    cycleEnd: dueText,
    dueDate: dueText,
    hasDueDate: true,
    period: label,
    daysLeft: isOverdue ? 0 : daysLeft,
    daysOverdue: isOverdue ? -daysLeft : 0,
    isOverdue,
    dueAt: `${dueText}T23:59:59`,
  };
}

/** Previous month period. Example: 2026-12 -> 2026-11. */
export function prevBillPeriod(period) {
  const match = /^(\d{4})-(\d{2})$/.exec(String(period ?? ''));
  if (!match) return null;
  const date = new Date(Date.UTC(Number(match[1]), Number(match[2]) - 2, 1));
  return toText(date).slice(0, 7);
}

/** Next month period. Example: 2026-11 -> 2026-12. */
export function nextBillPeriod(period) {
  const match = /^(\d{4})-(\d{2})$/.exec(String(period ?? ''));
  if (!match) return null;
  const date = new Date(Date.UTC(Number(match[1]), Number(match[2]), 1));
  return toText(date).slice(0, 7);
}

/** Adds cycle fields to a rent row. Status stays Paid/Pending in the table. */
export function withCycle(row, checkInDate, now = new Date(), dueDate = null) {
  if (!row) return null;
  const info = dueDateForPeriod(checkInDate, row.period, now, dueDate);
  if (!info) return row;

  const paid = row.status === 'Paid';
  return {
    ...row,
    cycleStart: info.cycleStart,
    cycleEnd: info.cycleEnd,
    dueDate: info.dueDate,
    dueAt: info.dueAt,
    hasDueDate: info.hasDueDate,
    daysLeft: info.daysLeft,
    daysOverdue: info.daysOverdue,
    isOverdue: !paid && info.isOverdue,
    effectiveStatus: paid ? 'Paid' : info.isOverdue ? 'Overdue' : 'Pending',
  };
}
