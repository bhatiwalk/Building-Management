import { requireAuth } from '../../middleware/auth.js';
import * as controller from './staff.controller.js';

const caretakerOnly = requireAuth(['caretaker']);
const guarded = (handler) => (req, res) => {
  caretakerOnly(req);
  return handler(req, res);
};

export function registerStaffRoutes(router) {
  router.get('/api/caretaker/summary', guarded(controller.summaryHandler));
  router.get('/api/caretaker/profile', guarded(controller.profileHandler));

  router.get('/api/caretaker/complaints', guarded(controller.complaintsHandler));
  router.put('/api/caretaker/complaints/:id', guarded(controller.setComplaintStatusHandler));

  router.get('/api/caretaker/visitors', guarded(controller.visitorsHandler));
  router.post('/api/caretaker/visitors', guarded(controller.createVisitorHandler));
  router.put('/api/caretaker/visitors/:id/checkout', guarded(controller.checkoutVisitorHandler));

  router.get('/api/caretaker/tankers', guarded(controller.tankersHandler));
  router.post('/api/caretaker/tankers', guarded(controller.createTankerHandler));

  router.get('/api/caretaker/notices', guarded(controller.noticesHandler));

  router.get('/api/caretaker/light-bills', guarded(controller.listLightBillsHandler));
  router.post('/api/caretaker/light-bill', guarded(controller.uploadLightBillHandler));
  router.delete('/api/caretaker/light-bills/:id', guarded(controller.deleteLightBillHandler));
}
