import { readJson, sendJson } from '../../http/respond.js';
import * as service from './notifications.service.js';

export const listNotificationsHandler = (req, res) =>
  sendJson(res, 200, service.listForUser(req.user));

export function markReadHandler(req, res) {
  sendJson(res, 200, service.markRead(req.user, req.params.id));
}

export async function registerDeviceTokenHandler(req, res) {
  const body = await readJson(req);
  sendJson(res, 200, service.registerDeviceToken(req.user, body.token, body.platform));
}

export function markAllReadHandler(req, res) {
  sendJson(res, 200, service.markAllRead(req.user));
}
