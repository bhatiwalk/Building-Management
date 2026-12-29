import { readJson, sendJson } from '../../http/respond.js';
import { saveImageUpload } from '../../http/upload.js';
import * as service from './admin.service.js';

const body = async (req) => readJson(req);

/* Dashboard */
export const dashboardHandler = (req, res) => sendJson(res, 200, service.dashboard());
export const optionsHandler = (req, res) => sendJson(res, 200, service.options());

/* Flats */
export const listFlatsHandler = (req, res) => sendJson(res, 200, service.listFlats());
export async function createFlatHandler(req, res) {
  sendJson(res, 201, service.createFlat(await body(req)));
}
export async function updateFlatHandler(req, res) {
  sendJson(res, 200, service.updateFlat(req.params.id, await body(req)));
}
export function notifyVacantFlatHandler(req, res) {
  sendJson(res, 200, service.notifyVacantFlatById(req.params.id));
}
export function deleteFlatHandler(req, res) {
  sendJson(res, 200, service.deleteFlat(req.params.id));
}
export async function setDueDatesHandler(req, res) {
  sendJson(res, 200, service.setDueDates(await body(req)));
}

/* Users & Access */
export const listUsersHandler = (req, res) => sendJson(res, 200, service.listUsers());
export async function createUserHandler(req, res) { sendJson(res, 201, service.createUser(await body(req))); }
export async function updateUserHandler(req, res) { sendJson(res, 200, service.updateUserAccess(req.params.id, await body(req), req.user.id)); }
export function toggleUserHandler(req, res) { sendJson(res, 200, service.toggleUserStatus(req.params.id, req.user.id)); }
export function approveUserHandler(req, res) { sendJson(res, 200, service.approveUser(req.params.id)); }
export function rejectUserHandler(req, res) { sendJson(res, 200, service.rejectUser(req.params.id)); }
export function deleteUserHandler(req, res) { sendJson(res, 200, service.deleteUserAccess(req.params.id, req.user.id)); }

/* Tenants */
export const listTenantsHandler = (req, res) => sendJson(res, 200, service.listTenants());
export async function createTenantHandler(req, res) {
  sendJson(res, 201, service.createTenant(await body(req)));
}
export async function updateTenantHandler(req, res) {
  sendJson(res, 200, service.updateTenant(req.params.id, await body(req)));
}
export function approveTenantHandler(req, res) {
  sendJson(res, 200, service.approveTenant(req.params.id));
}
export function deleteTenantHandler(req, res) {
  sendJson(res, 200, service.deleteTenant(req.params.id));
}

/* Staff */
export const listStaffHandler = (req, res) => sendJson(res, 200, service.listStaff());
export async function createStaffHandler(req, res) {
  sendJson(res, 201, service.createStaff(await body(req)));
}
export async function updateStaffHandler(req, res) {
  sendJson(res, 200, service.updateStaff(req.params.id, await body(req)));
}
export function deleteStaffHandler(req, res) {
  sendJson(res, 200, service.deleteStaff(req.params.id));
}

/* Owners */
export const listOwnersHandler = (req, res) => sendJson(res, 200, service.listOwners());
export async function createOwnerHandler(req, res) {
  sendJson(res, 201, service.createOwner(await body(req)));
}
export async function updateOwnerHandler(req, res) {
  sendJson(res, 200, service.updateOwner(req.params.id, await body(req)));
}
export function deleteOwnerHandler(req, res) {
  sendJson(res, 200, service.deleteOwner(req.params.id));
}

/* Rent */
export const listRentHandler = (req, res) =>
  sendJson(res, 200, service.listRent(req.query.get('period')));
export const listPaymentApprovalsHandler = (req, res) =>
  sendJson(res, 200, service.listPaymentApprovals(req.query.get('period')));
export async function generateRentHandler(req, res) {
  sendJson(res, 200, service.generateRent(await body(req)));
}
export async function payRentHandler(req, res) {
  sendJson(res, 200, service.payRent(req.params.id, await body(req)));
}
export function deleteRentHandler(req, res) {
  sendJson(res, 200, service.deleteRentRecord(req.params.id));
}
export const listLightBillsHandler = (req, res) =>
  sendJson(res, 200, service.listLightBills());
export async function setLightBillStatusHandler(req, res) {
  sendJson(res, 200, service.setLightBillStatus(req.params.id, await body(req)));
}
export function deleteLightBillHandler(req, res) {
  sendJson(res, 200, service.deleteLightBill(req.params.id));
}
export const listLeavingHandler = (req, res) => sendJson(res, 200, service.listLeaving());
export async function setLeavingStatusHandler(req, res) {
  sendJson(res, 200, service.setLeavingStatus(req.params.id, await body(req)));
}
export function paymentQrHandler(req, res) {
  sendJson(res, 200, service.getPaymentQr());
}
export async function uploadPaymentQrHandler(req, res) {
  const url = await saveImageUpload(req, 'qr');
  sendJson(res, 200, service.setPaymentQr(url, req.query.get('slot') ?? 1));
}
export async function setPaymentQrAssignmentsHandler(req, res) {
  sendJson(res, 200, service.setPaymentQrAssignments(await body(req)));
}

/* Complaints */
export const listComplaintsHandler = (req, res) =>
  sendJson(res, 200, service.listComplaints(req.query.get('status')));
export async function createComplaintHandler(req, res) {
  sendJson(res, 201, service.createComplaint(await body(req), req.user.id));
}
export async function setComplaintStatusHandler(req, res) {
  sendJson(res, 200, service.setComplaintStatus(req.params.id, await body(req)));
}

/* Notices */
export const listNoticesHandler = (req, res) => sendJson(res, 200, service.listNotices());
export async function createNoticeHandler(req, res) {
  sendJson(res, 201, service.createNotice(await body(req), req.user.id));
}
export function deleteNoticeHandler(req, res) {
  sendJson(res, 200, service.deleteNotice(req.params.id));
}

/* Visitors */
export const listVisitorsHandler = (req, res) => sendJson(res, 200, service.listVisitors());
export async function createVisitorHandler(req, res) {
  sendJson(res, 201, service.createVisitor(await body(req), req.user.full_name));
}
export function checkoutVisitorHandler(req, res) {
  sendJson(res, 200, service.checkoutVisitor(req.params.id));
}
export function deleteVisitorHandler(req, res) {
  sendJson(res, 200, service.deleteVisitor(req.params.id));
}

/* Tankers */
export const listTankersHandler = (req, res) => sendJson(res, 200, service.listTankers());
export async function createTankerHandler(req, res) {
  sendJson(res, 201, service.createTanker(await body(req), req.user.full_name));
}
export function deleteTankerHandler(req, res) {
  sendJson(res, 200, service.deleteTanker(req.params.id));
}

/* Reports */
export const reportHandler = (req, res) =>
  sendJson(res, 200, service.report(req.query.get('year'), req.query.get('period')));
export const listWaterHandler = (req, res) => sendJson(res, 200, service.listWater());

/* Expenses */
export const listExpensesHandler = (req, res) => sendJson(res, 200, service.listExpenses(req.query.get('period')));
export async function createExpenseHandler(req, res) {
  sendJson(res, 201, service.createExpense(await body(req)));
}
export async function updateExpenseHandler(req, res) {
  sendJson(res, 200, service.updateExpense(req.params.id, await body(req)));
}
export function deleteExpenseHandler(req, res) {
  sendJson(res, 200, service.deleteExpense(req.params.id));
}

/* Water bills */
export const listWaterBillsHandler = (req, res) => sendJson(res, 200, service.listWaterBills());
export async function createWaterBillHandler(req, res) {
  sendJson(res, 201, service.createWaterBill(await body(req)));
}
export async function updateWaterBillHandler(req, res) {
  sendJson(res, 200, service.updateWaterBill(req.params.id, await body(req)));
}
export function deleteWaterBillHandler(req, res) {
  sendJson(res, 200, service.deleteWaterBill(req.params.id));
}

/* Parking */
export const listParkingHandler = (req, res) => sendJson(res, 200, service.listParking());
export async function createParkingHandler(req, res) {
  sendJson(res, 201, service.createParking(await body(req)));
}
export async function updateParkingHandler(req, res) {
  sendJson(res, 200, service.updateParking(req.params.id, await body(req)));
}
export function deleteParkingHandler(req, res) {
  sendJson(res, 200, service.deleteParking(req.params.id));
}

/* Vendors */
export const listVendorsHandler = (req, res) => sendJson(res, 200, service.listVendors());
export async function createVendorHandler(req, res) {
  sendJson(res, 201, service.createVendor(await body(req)));
}
export async function updateVendorHandler(req, res) {
  sendJson(res, 200, service.updateVendor(req.params.id, await body(req)));
}
export function deleteVendorHandler(req, res) {
  sendJson(res, 200, service.deleteVendor(req.params.id));
}
