import { readJson, sendJson } from '../../http/respond.js';
import { saveImageUpload } from '../../http/upload.js';
import { badRequest } from '../../http/respond.js';
import {
  cancelLeaving,
  createComplaint,
  getComplaints,
  getNotices,
  getProfile,
  getRentHistory,
  getSummary,
  submitLeaving,
  submitPayment,
} from './tenant.service.js';

export function summaryHandler(req, res) {
  sendJson(res, 200, getSummary(req.user));
}

export function profileHandler(req, res) {
  sendJson(res, 200, getProfile(req.user));
}

export function rentHandler(req, res) {
  const year = Number(req.query.get('year')) || new Date().getFullYear();
  sendJson(res, 200, getRentHistory(req.user, year));
}

export function noticesHandler(req, res) {
  sendJson(res, 200, getNotices());
}

export function complaintsHandler(req, res) {
  sendJson(res, 200, getComplaints(req.user));
}

export async function createComplaintHandler(req, res) {
  const body = await readJson(req);
  sendJson(res, 201, createComplaint(req.user, body));
}

export async function submitLeavingHandler(req, res) {
  const body = await readJson(req);
  sendJson(res, 201, submitLeaving(req.user, body));
}

export function cancelLeavingHandler(req, res) {
  sendJson(res, 200, cancelLeaving(req.user));
}

export async function submitPaymentHandler(req, res) {
  const method = req.query.get('method') || req.headers['x-payment-method'] || '';
  if (!method) throw badRequest('Choose UPI');
  const screenshotUrl = await saveImageUpload(req, 'screenshots');
  sendJson(res, 200, submitPayment(req.user, req.params.period, method, screenshotUrl));
}
