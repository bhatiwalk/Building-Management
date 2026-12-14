import { requireAuth } from '../../middleware/auth.js';
import {
  cancelLeavingHandler,
  complaintsHandler,
  createComplaintHandler,
  noticesHandler,
  profileHandler,
  rentHandler,
  submitLeavingHandler,
  summaryHandler,
  submitPaymentHandler,
} from './tenant.controller.js';

const tenantOnly = requireAuth(['tenant']);

/** Route handler that checks the login first, then runs the controller. */
const guarded = (controller) => (req, res) => {
  tenantOnly(req);
  return controller(req, res);
};

export function registerTenantRoutes(router) {
  router.get('/api/tenant/summary', guarded(summaryHandler));
  router.get('/api/tenant/profile', guarded(profileHandler));
  router.get('/api/tenant/rent', guarded(rentHandler));
  router.get('/api/tenant/notices', guarded(noticesHandler));
  router.get('/api/tenant/complaints', guarded(complaintsHandler));
  router.post('/api/tenant/complaints', guarded(createComplaintHandler));
  router.post('/api/tenant/rent/:period/pay', guarded(submitPaymentHandler));
  router.post('/api/tenant/leaving', guarded(submitLeavingHandler));
  router.post('/api/tenant/leaving/cancel', guarded(cancelLeavingHandler));
}
