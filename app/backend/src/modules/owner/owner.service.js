import { currentPeriod, periodLabel } from '../../utils/id.js';
import * as flats from '../../models/flat.model.js';
import * as rent from '../../models/rent.model.js';
import * as complaints from '../../models/complaint.model.js';
import * as notices from '../../models/notice.model.js';
import * as staff from '../../models/staff.model.js';
import * as users from '../../models/user.model.js';
import { personDto, rentDto } from '../shared/people.js';
import * as admin from '../admin/admin.service.js';

export function profile(user) {
  return { owner: personDto(user) };
}

export function summary(user) {
  const period = currentPeriod();
  const flatStats = flats.countByStatus() ?? {};
  const monthRent = rent.sumByPeriod(period) ?? {};
  const complaintStats = complaints.countByStatus() ?? {};

  return {
    owner: personDto(user),
    period,
    periodLabel: periodLabel(period),
    flats: {
      total: flatStats.total ?? 0,
      occupied: flatStats.occupied ?? 0,
      vacant: flatStats.vacant ?? 0,
    },
    rent: {
      collected: monthRent.collected ?? 0,
      pending: monthRent.pending ?? 0,
      paidCount: monthRent.paidCount ?? 0,
      pendingCount: (monthRent.total ?? 0) - (monthRent.paidCount ?? 0),
    },
    complaints: {
      total: complaintStats.total ?? 0,
      open: complaintStats.open ?? 0,
      closed: complaintStats.closed ?? 0,
    },
    staffCount: staff.countActive(),
    pendingRequests: users.listPending().map(personDto),
    notices: notices.listAll().slice(0, 3).map((row) => ({
      id: row.id,
      title: row.title,
      content: row.content,
      date: row.created_at,
      isPinned: Boolean(row.is_pinned),
    })),
  };
}

export const listFlats = () => admin.listFlats();

export function rentYear(year) {
  const value = Number(year) || new Date().getFullYear();
  const rows = rent.listByYear(value);
  const flatRows = new Map(flats.listAll().map((row) => [row.flat_number, row]));
  const totals = rent.sumByYear(value) ?? { collected: 0, pending: 0 };

  return {
    year: value,
    collected: totals.collected ?? 0,
    pending: totals.pending ?? 0,
    payments: rows.map((row) =>
      rentDto(row, {
        tenantName: flatRows.get(row.flat_number)?.tenant_name ?? null,
        checkInDate: flatRows.get(row.flat_number)?.check_in_date ?? null,
        dueDate: flatRows.get(row.flat_number)?.due_date ?? null,
      }),
    ),
    report: admin.report(value),
  };
}

export const listComplaints = () => admin.listComplaints();

export const listStaff = () => admin.listStaff();

export const listNotices = () => admin.listNotices();
