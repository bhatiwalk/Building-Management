import { createRouter } from './http/router.js';
import { registerAuthRoutes } from './modules/auth/auth.routes.js';
import { registerAdminRoutes } from './modules/admin/admin.routes.js';
import { registerStaffRoutes } from './modules/staff/staff.routes.js';
import { registerOwnerRoutes } from './modules/owner/owner.routes.js';
import { registerTenantRoutes } from './modules/tenant/tenant.routes.js';
import { registerPublicRoutes } from './modules/public/public.routes.js';
import { registerNotificationRoutes } from './modules/notifications/notifications.routes.js';
import { countUsers } from './models/user.model.js';

export function buildRouter() {
  const router = createRouter();

  router.get('/api/health', (req, res) => {
    res.writeHead(200, { 'content-type': 'application/json; charset=utf-8' });
    res.end(JSON.stringify({ ok: true, users: countUsers(), time: new Date().toISOString() }));
  });

  registerAuthRoutes(router);
  registerPublicRoutes(router);
  registerTenantRoutes(router);
  registerStaffRoutes(router);
  registerOwnerRoutes(router);
  registerAdminRoutes(router);
  registerNotificationRoutes(router);

  return router;
}
