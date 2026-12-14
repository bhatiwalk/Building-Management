import { requireAuth } from '../../middleware/auth.js';
import { loginHandler, meHandler, registerHandler } from './auth.controller.js';

export function registerAuthRoutes(router) {
  // One login for everyone. The answer carries the role.
  router.post('/api/auth/login', (req, res) => loginHandler(req, res));

  // One endpoint per app. The role check keeps the apps apart.
  router.post('/api/auth/admin/login', (req, res) => loginHandler(req, res, 'admin'));
  router.post('/api/auth/tenant/login', (req, res) => loginHandler(req, res, 'tenant'));
  router.post('/api/auth/caretaker/login', (req, res) => loginHandler(req, res, 'caretaker'));
  router.post('/api/auth/owner/login', (req, res) => loginHandler(req, res, 'owner'));

  // New flat member. The admin approves the request.
  router.post('/api/auth/register', (req, res) => registerHandler(req, res));

  // Any signed-in user
  router.get('/api/auth/me', (req, res) => {
    requireAuth()(req);
    meHandler(req, res);
  });
}
