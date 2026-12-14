import { requireAuth } from '../../middleware/auth.js';
import { sendJson } from '../../http/respond.js';
import * as service from './owner.service.js';

const ownerOnly = requireAuth(['owner']);
const guarded = (handler) => (req, res) => {
  ownerOnly(req);
  return handler(req, res);
};

export function registerOwnerRoutes(router) {
  router.get('/api/owner/summary', guarded((req, res) => sendJson(res, 200, service.summary(req.user))));
  router.get('/api/owner/profile', guarded((req, res) => sendJson(res, 200, service.profile(req.user))));
  router.get('/api/owner/flats', guarded((req, res) => sendJson(res, 200, service.listFlats())));
  router.get('/api/owner/rent', guarded((req, res) =>
    sendJson(res, 200, service.rentYear(req.query.get('year')))));
  router.get('/api/owner/complaints', guarded((req, res) => sendJson(res, 200, service.listComplaints())));
  router.get('/api/owner/staff', guarded((req, res) => sendJson(res, 200, service.listStaff())));
  router.get('/api/owner/notices', guarded((req, res) => sendJson(res, 200, service.listNotices())));
  router.get('/api/owner/report', guarded((req, res) =>
    sendJson(res, 200, service.rentYear(req.query.get('year')))));
}
