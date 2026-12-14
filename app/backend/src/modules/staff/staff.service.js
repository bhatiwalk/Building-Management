import { badRequest, notFound } from '../../http/respond.js';
import { currentPeriod, periodLabel } from '../../utils/id.js';
import * as flats from '../../models/flat.model.js';
import * as complaints from '../../models/complaint.model.js';
import * as notices from '../../models/notice.model.js';
import * as visitors from '../../models/visitor.model.js';
import * as tankers from '../../models/tanker.model.js';
import * as staff from '../../models/staff.model.js';
import { complaintDto, noticeDto, tankerDto, visitorDto } from '../shared/people.js';
import * as lightBills from '../../models/lightBill.model.js';
import { notifyRoles } from '../notifications/notifications.service.js';
import { newId } from '../../utils/id.js';
import * as admin from '../admin/admin.service.js';

function staffOf(user) {
  return staff.findByUserId(user.id);
}

function staffDto(user) {
  const record = staffOf(user);
  return {
    id: user.id,
    name: user.full_name,
    email: user.email,
    phone: user.phone,
    role: user.staff_role ?? record?.role ?? 'Staff',
    employmentType: record?.employment_type ?? null,
    monthlySalary: record?.monthly_salary ?? null,
    joinDate: user.join_date ?? record?.join_date ?? null,
    address: user.address ?? record?.address ?? null,
    aadharNumber: user.aadhar_number ?? record?.aadhar_number ?? null,
    status: user.status,
  };
}

export function profile(user) {
  return { staff: staffDto(user) };
}

export function summary(user) {
  const period = currentPeriod();
  const flatStats = flats.countByStatus() ?? {};
  const complaintStats = complaints.countByStatus() ?? {};
  const tankerMonth = tankers.countMonth() ?? {};

  return {
    staff: staffDto(user),
    period,
    periodLabel: periodLabel(period),
    flats: {
      total: flatStats.total ?? 0,
      occupied: flatStats.occupied ?? 0,
      vacant: flatStats.vacant ?? 0,
    },
    complaints: {
      total: complaintStats.total ?? 0,
      open: complaintStats.open ?? 0,
      inProgress: complaintStats.inProgress ?? 0,
      closed: complaintStats.closed ?? 0,
    },
    visitorsToday: visitors.countToday(),
    visitorsInside: visitors.listInside().map(visitorDto),
    tankersThisMonth: { count: tankerMonth.total ?? 0, amount: tankerMonth.amount ?? 0 },
    latestTankers: tankers.listAll().slice(0, 3).map(tankerDto),
    notices: notices.listAll().slice(0, 3).map(noticeDto),
    complaintList: complaints.listAll().slice(0, 5).map(complaintDto),
  };
}

export const listComplaints = () => admin.listComplaints();

export function setComplaintStatus(id, body) {
  const existing = complaints.findById(id);
  if (!existing) throw notFound('Complaint not found');
  return admin.setComplaintStatus(id, body);
}

export const listVisitors = () => admin.listVisitors();

export const addVisitor = (user, body) => admin.createVisitor(body, user.full_name);

export const checkoutVisitor = (id) => admin.checkoutVisitor(id);

export const listTankers = () => admin.listTankers();

export const addTanker = (user, body) => admin.createTanker(body, user.full_name);

export const listNotices = () => admin.listNotices();

/* Light bill (electricity bill) photo uploaded by staff. The admin
   and owner approve it from the Light Bills module. */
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

export function submitLightBill(user, imageUrl, note) {
  const id = newId();
  lightBills.insertLightBill({
    id,
    imageUrl,
    note: String(note ?? '').trim() || null,
    uploadedBy: user.id,
    staffName: user.full_name,
  });
  notifyRoles(['admin', 'owner'], {
    type: 'lightbill_submitted',
    title: 'New light bill photo',
    body: `${user.full_name} uploaded a light bill photo${String(note ?? '').trim() ? `: ${String(note).trim()}` : ''}`,
  });
  return { lightBill: lightBillDto(lightBills.findById(id)) };
}

export function listMyLightBills(user) {
  return { lightBills: lightBills.listByUser(user.id).map(lightBillDto) };
}

export function deleteMyLightBill(user, id) {
  const existing = lightBills.findById(id);
  if (!existing || existing.uploaded_by !== user.id) throw notFound('Light bill upload not found');
  if (existing.status === 'Approved') {
    throw badRequest('This light bill is already approved');
  }
  lightBills.removeLightBill(id);
  return { deleted: true };
}
