import * as notifications from '../../models/notification.model.js';
import * as users from '../../models/user.model.js';
import * as flats from '../../models/flat.model.js';
import * as rent from '../../models/rent.model.js';
import { newId, currentPeriod } from '../../utils/id.js';
import { dueDateForPeriod } from '../../utils/rentCycle.js';
import * as deviceTokens from '../../models/deviceToken.model.js';
import { badRequest } from '../../http/respond.js';
import { sendPushToUser } from './push.service.js';

function toDto(row) {
  if (!row) return null;
  return {
    id: row.id,
    type: row.type,
    title: row.title,
    body: row.body,
    isRead: Boolean(row.is_read),
    createdAt: row.created_at,
  };
}

/** Save one notification for one user. */
export function notifyUser(userId, type, title, body) {
  if (!userId) return;
  notifications.insertNotification({ id: newId(), userId, type, title, body });
  sendPushToUser(userId, { title, body, data: { type } }).catch(() => {});
}

export function registerDeviceToken(user, token, platform) {
  const value = String(token ?? '').trim();
  if (!value) throw badRequest('Device token is required');
  deviceTokens.upsertToken({
    token: value,
    userId: user.id,
    platform: String(platform ?? '').slice(0, 30) || null,
  });
  return { registered: true };
}

/** Save a notification for every active user with one of these roles. */
export function notifyRoles(roles, { type, title, body, excludeUserId = null }) {
  const audience = users
    .listAll()
    .filter((user) => user.is_active && roles.includes(user.role) && user.id !== excludeUserId);
  for (const user of audience) {
    notifyUser(user.id, type, title, body);
  }
}

/** Notify the flat member login linked to a flat (if any). */
export function notifyFlatTenant(flatNumber, { type, title, body }) {
  if (!flatNumber) return;
  const member = users
    .listByRole('tenant')
    .find((user) => user.flat_number === flatNumber && user.is_active);
  if (member) notifyUser(member.id, type, title, body);
}

/** Rent due reminder for a member, rebuilt fresh on every fetch. */
function rentDueItem(user) {
  if (user.role !== 'tenant' || !user.flat_number) return null;
  const flat = flats.findByNumber(user.flat_number);
  if (!flat) return null;
  const today = currentPeriod();
  const bill = rent
    .listByFlat(flat.flat_number)
    .filter((row) => row.status !== 'Paid' && row.period <= today)
    .sort((a, b) => a.period.localeCompare(b.period))[0];
  if (!bill) return null;

  const info = dueDateForPeriod(flat.check_in_date, bill.period, new Date(), flat.due_date);
  if (!info?.dueDate) return null;

  const overdue = (info.daysOverdue ?? 0) > 0;
  const daysLeft = info.daysLeft ?? 0;
  if (!overdue && daysLeft > 5) return null;

  const title = overdue
    ? 'Rent overdue'
    : daysLeft <= 0
      ? 'Rent due today'
      : `Rent due in ${daysLeft} day${daysLeft === 1 ? '' : 's'}`;
  const detail = overdue
    ? `Overdue by ${info.daysOverdue} day${info.daysOverdue === 1 ? '' : 's'}`
    : daysLeft <= 0
      ? 'Due today'
      : `${daysLeft} day${daysLeft === 1 ? '' : 's'} left`;
  return {
    id: null,
    type: 'rent_due',
    title,
    body: `Flat ${flat.flat_number} · ₹${bill.amount} · Due ${info.dueDate} · ${detail}`,
    isRead: true,
    createdAt: info.dueDate,
  };
}

export function listForUser(user) {
  const rows = notifications.listByUser(user.id).map(toDto);
  const due = rentDueItem(user);
  return {
    notifications: due ? [due, ...rows] : rows,
    unreadCount: notifications.countUnread(user.id),
  };
}

export function markRead(user, id) {
  notifications.markRead(id, user.id);
  return { unreadCount: notifications.countUnread(user.id) };
}

export function markAllRead(user) {
  notifications.markAllRead(user.id);
  return { unreadCount: 0 };
}
