import { requireAuth } from '../../middleware/auth.js';
import * as controller from './notifications.controller.js';

export function registerNotificationRoutes(router) {
  const anyUser = requireAuth([]);
  const guarded = (handler) => (req, res) => {
    anyUser(req);
    return handler(req, res);
  };

  router.get('/api/notifications', guarded(controller.listNotificationsHandler));
  router.post('/api/notifications/device-token', guarded(controller.registerDeviceTokenHandler));
  router.post('/api/notifications/read-all', guarded(controller.markAllReadHandler));
  router.post('/api/notifications/:id/read', guarded(controller.markReadHandler));
}
