import { badRequest, readJson, sendJson } from '../../http/respond.js';
import { saveImageUpload } from '../../http/upload.js';
import * as service from './staff.service.js';

const body = async (req) => readJson(req);

export const summaryHandler = (req, res) => sendJson(res, 200, service.summary(req.user));
export const profileHandler = (req, res) => sendJson(res, 200, service.profile(req.user));

export const complaintsHandler = (req, res) => sendJson(res, 200, service.listComplaints());
export async function setComplaintStatusHandler(req, res) {
  sendJson(res, 200, service.setComplaintStatus(req.params.id, await body(req)));
}

export const visitorsHandler = (req, res) => sendJson(res, 200, service.listVisitors());
export async function createVisitorHandler(req, res) {
  sendJson(res, 201, service.addVisitor(req.user, await body(req)));
}
export function checkoutVisitorHandler(req, res) {
  sendJson(res, 200, service.checkoutVisitor(req.params.id));
}

export const tankersHandler = (req, res) => sendJson(res, 200, service.listTankers());
export async function createTankerHandler(req, res) {
  sendJson(res, 201, service.addTanker(req.user, await body(req)));
}

export const noticesHandler = (req, res) => sendJson(res, 200, service.listNotices());

export const listLightBillsHandler = (req, res) =>
  sendJson(res, 200, service.listMyLightBills(req.user));

export async function uploadLightBillHandler(req, res) {
  const note = req.query.get('note') || '';
  const imageUrl = await saveImageUpload(req, 'light-bills');
  if (!imageUrl) throw badRequest('Upload the light bill photo');
  sendJson(res, 201, service.submitLightBill(req.user, imageUrl, note));
}

export function deleteLightBillHandler(req, res) {
  sendJson(res, 200, service.deleteMyLightBill(req.user, req.params.id));
}
