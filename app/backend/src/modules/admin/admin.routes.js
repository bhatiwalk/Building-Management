import { requireAuth } from '../../middleware/auth.js';
import * as controller from './admin.controller.js';

// The owner uses this same panel with the same full access as the admin.
const adminOnly = requireAuth(['admin', 'owner']);
const guarded = (handler) => (req, res) => {
  adminOnly(req);
  return handler(req, res);
};

export function registerAdminRoutes(router) {
  router.get('/api/admin/summary', guarded(controller.dashboardHandler));
  router.get('/api/admin/options', guarded(controller.optionsHandler));

  // Flats
  router.get('/api/admin/flats', guarded(controller.listFlatsHandler));
  router.post('/api/admin/flats', guarded(controller.createFlatHandler));
  router.put('/api/admin/flats/:id', guarded(controller.updateFlatHandler));
  router.delete('/api/admin/flats/:id', guarded(controller.deleteFlatHandler));
  router.post('/api/admin/flats/:id/notify-vacant', guarded(controller.notifyVacantFlatHandler));
  router.put('/api/admin/rent-due-dates', guarded(controller.setDueDatesHandler));

  // Flat members (tenants)
  router.get('/api/admin/tenants', guarded(controller.listTenantsHandler));
  router.post('/api/admin/tenants', guarded(controller.createTenantHandler));
  router.put('/api/admin/tenants/:id', guarded(controller.updateTenantHandler));
  router.post('/api/admin/tenants/:id/approve', guarded(controller.approveTenantHandler));
  router.delete('/api/admin/tenants/:id', guarded(controller.deleteTenantHandler));

  // Staff / caretakers
  router.get('/api/admin/staff', guarded(controller.listStaffHandler));
  router.post('/api/admin/staff', guarded(controller.createStaffHandler));
  router.put('/api/admin/staff/:id', guarded(controller.updateStaffHandler));
  router.delete('/api/admin/staff/:id', guarded(controller.deleteStaffHandler));

  // Building owners
  router.get('/api/admin/owners', guarded(controller.listOwnersHandler));
  router.post('/api/admin/owners', guarded(controller.createOwnerHandler));
  router.put('/api/admin/owners/:id', guarded(controller.updateOwnerHandler));
  router.delete('/api/admin/owners/:id', guarded(controller.deleteOwnerHandler));

  // Rent
  router.get('/api/admin/rent', guarded(controller.listRentHandler));
  router.get('/api/admin/rent/approvals', guarded(controller.listPaymentApprovalsHandler));
  router.post('/api/admin/rent/generate', guarded(controller.generateRentHandler));
  router.put('/api/admin/rent/:id', guarded(controller.payRentHandler));
  router.delete('/api/admin/rent/:id', guarded(controller.deleteRentHandler));
  router.get('/api/admin/payment-qr', guarded(controller.paymentQrHandler));
  router.post('/api/admin/payment-qr', guarded(controller.uploadPaymentQrHandler));
  router.put('/api/admin/payment-qr-assignments', guarded(controller.setPaymentQrAssignmentsHandler));
  router.get('/api/admin/light-bills', guarded(controller.listLightBillsHandler));
  router.put('/api/admin/light-bills/:id', guarded(controller.setLightBillStatusHandler));
  router.delete('/api/admin/light-bills/:id', guarded(controller.deleteLightBillHandler));
  router.get('/api/admin/leaving', guarded(controller.listLeavingHandler));
  router.put('/api/admin/leaving/:id', guarded(controller.setLeavingStatusHandler));

  // Complaints
  router.get('/api/admin/complaints', guarded(controller.listComplaintsHandler));
  router.post('/api/admin/complaints', guarded(controller.createComplaintHandler));
  router.put('/api/admin/complaints/:id', guarded(controller.setComplaintStatusHandler));

  // Notices
  router.get('/api/admin/notices', guarded(controller.listNoticesHandler));
  router.post('/api/admin/notices', guarded(controller.createNoticeHandler));
  router.delete('/api/admin/notices/:id', guarded(controller.deleteNoticeHandler));

  // Visitors
  router.get('/api/admin/visitors', guarded(controller.listVisitorsHandler));
  router.post('/api/admin/visitors', guarded(controller.createVisitorHandler));
  router.put('/api/admin/visitors/:id/checkout', guarded(controller.checkoutVisitorHandler));
  router.delete('/api/admin/visitors/:id', guarded(controller.deleteVisitorHandler));

  // Users & Access
  router.get('/api/admin/users', guarded(controller.listUsersHandler));
  router.post('/api/admin/users', guarded(controller.createUserHandler));
  router.put('/api/admin/users/:id', guarded(controller.updateUserHandler));
  router.post('/api/admin/users/:id/toggle', guarded(controller.toggleUserHandler));
  router.post('/api/admin/users/:id/approve', guarded(controller.approveUserHandler));
  router.post('/api/admin/users/:id/reject', guarded(controller.rejectUserHandler));
  router.delete('/api/admin/users/:id', guarded(controller.deleteUserHandler));

  // Water (bills + tankers)
  router.get('/api/admin/water', guarded(controller.listWaterHandler));
  router.get('/api/admin/tankers', guarded(controller.listTankersHandler));
  router.post('/api/admin/tankers', guarded(controller.createTankerHandler));
  router.delete('/api/admin/tankers/:id', guarded(controller.deleteTankerHandler));

  // Reports
  router.get('/api/admin/reports', guarded(controller.reportHandler));

  // Expenses
  router.get('/api/admin/expenses', guarded(controller.listExpensesHandler));
  router.post('/api/admin/expenses', guarded(controller.createExpenseHandler));
  router.put('/api/admin/expenses/:id', guarded(controller.updateExpenseHandler));
  router.delete('/api/admin/expenses/:id', guarded(controller.deleteExpenseHandler));

  // Water bills
  router.get('/api/admin/water-bills', guarded(controller.listWaterBillsHandler));
  router.post('/api/admin/water-bills', guarded(controller.createWaterBillHandler));
  router.put('/api/admin/water-bills/:id', guarded(controller.updateWaterBillHandler));
  router.delete('/api/admin/water-bills/:id', guarded(controller.deleteWaterBillHandler));

  // Parking
  router.get('/api/admin/parking', guarded(controller.listParkingHandler));
  router.post('/api/admin/parking', guarded(controller.createParkingHandler));
  router.put('/api/admin/parking/:id', guarded(controller.updateParkingHandler));
  router.delete('/api/admin/parking/:id', guarded(controller.deleteParkingHandler));

  // Vendors
  router.get('/api/admin/vendors', guarded(controller.listVendorsHandler));
  router.post('/api/admin/vendors', guarded(controller.createVendorHandler));
  router.put('/api/admin/vendors/:id', guarded(controller.updateVendorHandler));
  router.delete('/api/admin/vendors/:id', guarded(controller.deleteVendorHandler));
}
