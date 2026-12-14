import crypto from 'node:crypto';

export const newId = () => crypto.randomUUID();

/** Current month as YYYY-MM. */
export function currentPeriod(date = new Date()) {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  return `${year}-${month}`;
}

/** "2026-12" -> "December 2026" */
export function periodLabel(period) {
  const [year, month] = String(period || '').split('-').map(Number);
  if (!year || !month) return String(period || '');
  const names = ['January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'];
  return `${names[month - 1]} ${year}`;
}
