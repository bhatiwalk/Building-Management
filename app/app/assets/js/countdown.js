/** Rent day line. It shows the number of days only. No date. No clock.
 *  It shows nothing when 6 or more days are left. */
export function dayLine(rent) {
  if (!rent || rent.status === 'Paid') return null;
  if (!rent.dueDate) return 'No due date set';
  if (rent.status === 'Overdue') {
    const days = rent.daysOverdue ?? 0;
    return `Overdue by ${days} day${days === 1 ? '' : 's'}`;
  }
  const left = rent.daysLeft ?? 0;
  if (left <= 0) return 'Due today';
  if (left > 5) return null;
  return `Due in ${left} day${left === 1 ? '' : 's'}`;
}
