#!/usr/bin/env node
/**
 * Rent payment -> admin approval test.
 *
 *   BASE=http://127.0.0.1:4101 node scripts/rent-approval-test.mjs
 *
 * It covers:
 *   - the admin panel offers exactly Cash, Card and UPI
 *   - the member uploads a payment screenshot (rent stays pending)
 *   - the admin sees the screenshot and the "awaiting approval" marker
 *   - the admin approves with a method -> rent becomes Paid
 *   - the member sees "rent collected" details (method, date, receipt)
 *   - undo clears the marker so the member can submit again
 *   - every row and file the test created is removed
 *
 * Start a throwaway server first, for example:
 *   PORT=4101 DB_PATH=%TEMP%\sadguru-rent-test.db node src/server.js
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const BASE = (process.env.BASE || 'http://127.0.0.1:4101').replace(/\/+$/, '');
const PASSWORD = 'Test@12345';
const stamp = Date.now().toString(36);
const failures = [];
let pass = 0;

const here = path.dirname(fileURLToPath(import.meta.url));
const uploadsDir = path.join(here, '..', 'data', 'uploads');

function check(label, expected, actual, note = '') {
  if (String(expected) === String(actual)) {
    pass += 1;
    console.log(`ok   ${label.padEnd(56)} ${actual}`);
  } else {
    failures.push({ label, expected, actual, note });
    console.log(`FAIL ${label.padEnd(56)} got ${actual} want ${expected} ${note}`);
  }
}

async function call(method, urlPath, { token, body, headers = {}, raw } = {}) {
  const sendHeaders = { accept: 'application/json', ...headers };
  let payload;
  if (raw !== undefined) payload = raw;
  else if (body !== undefined) {
    sendHeaders['content-type'] = 'application/json';
    payload = JSON.stringify(body);
  }
  if (token) sendHeaders.authorization = `Bearer ${token}`;

  const response = await fetch(`${BASE}${urlPath}`, { method, headers: sendHeaders, body: payload });
  const text = await response.text();
  let data = {};
  try { data = text ? JSON.parse(text) : {}; } catch { data = { raw: text }; }
  return { status: response.status, data };
}

const login = (email, password) =>
  call('POST', '/api/auth/login', { body: { email, password } });

/* A real 1x1 PNG so the upload helper accepts the file. */
const PNG = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jX8sAAAAASUVORK5CYII=',
  'base64',
);

const created = { flats: [], users: [], rents: [], files: [] };

async function cleanup(adminToken) {
  for (const id of created.rents) {
    await call('DELETE', `/api/admin/rent/${id}`, { token: adminToken }).catch(() => {});
  }
  for (const id of created.users) {
    await call('DELETE', `/api/admin/users/${id}`, { token: adminToken }).catch(() => {});
  }
  for (const id of created.flats) {
    await call('DELETE', `/api/admin/flats/${id}`, { token: adminToken }).catch(() => {});
  }
  for (const file of created.files) {
    try { fs.unlinkSync(file); } catch { /* already gone */ }
  }
}

async function main() {
  console.log(`Rent approval test against ${BASE}\n`);

  const admin = await login('admin@sadguru.local', 'Admin@123');
  check('admin login', 200, admin.status, JSON.stringify(admin.data));
  const adminToken = admin.data?.token;
  if (!adminToken) throw new Error('Cannot continue without an admin login');

  const period = new Date().toISOString().slice(0, 7);

  /* ---------------- payment methods ---------------- */
  const before = await call('GET', `/api/admin/rent?period=${period}`, { token: adminToken });
  check('admin rent list opens', 200, before.status, JSON.stringify(before.data));
  check('admin methods are Cash, Card, UPI', 'Cash,Card,UPI', (before.data?.methods ?? []).join(','));

  /* ---------------- flat + member ---------------- */
  const flatNumber = `TR${stamp.slice(-5)}`.toUpperCase();
  const flatResult = await call('POST', '/api/admin/flats', {
    token: adminToken,
    body: { flatNumber, flatType: '2 BHK', status: 'Active', monthlyRent: 12000, securityDeposit: 24000, dueDate: `${period}-05` },
  });
  check('test flat created', 201, flatResult.status, JSON.stringify(flatResult.data));
  if (flatResult.data?.flat?.id) created.flats.push(flatResult.data.flat.id);

  const email = `rentmember.${stamp}@sadguru.local`;
  const memberResult = await call('POST', '/api/admin/users', {
    token: adminToken,
    body: {
      fullName: `Rent Member ${stamp}`,
      email,
      phone: '9876500000',
      password: PASSWORD,
      role: 'tenant',
      status: 'Active',
      flatNumber,
    },
  });
  check('member login created', 201, memberResult.status, JSON.stringify(memberResult.data));
  if (memberResult.data?.user?.id) created.users.push(memberResult.data.user.id);

  const member = await login(email, PASSWORD);
  check('member login', 200, member.status, JSON.stringify(member.data));
  const memberToken = member.data?.token;
  if (!memberToken) throw new Error('Cannot continue without a member login');

  /* ---------------- bill + screenshot ---------------- */
  const generate = await call('POST', '/api/admin/rent/generate', {
    token: adminToken,
    body: { period },
  });
  check('bill generated', 200, generate.status, JSON.stringify(generate.data));

  let list = await call('GET', `/api/admin/rent?period=${period}`, { token: adminToken });
  let row = (list.data?.payments ?? []).find((item) => item.flatNumber === flatNumber);
  check('bill row exists', true, Boolean(row));
  // Effective status can be Overdue (due date passed); stored status is Pending.
  check('bill starts Pending', 'Pending', row?.rawStatus ?? row?.status);
  check('bill has no screenshot yet', null, row?.screenshotUrl ?? null);
  if (row?.id) created.rents.push(row.id);

  const pay = await call('POST', `/api/tenant/rent/${period}/pay`, {
    token: memberToken,
    headers: { 'content-type': 'image/png', 'x-payment-method': 'UPI' },
    raw: PNG,
  });
  check('member submits payment', 200, pay.status, JSON.stringify(pay.data));
  check('payment is not auto-paid', false, pay.data?.payment?.status === 'Paid');
  check('payment has submittedAt', true, Boolean(pay.data?.payment?.submittedAt));
  check('payment has screenshotUrl', true, Boolean(pay.data?.payment?.screenshotUrl));
  if (pay.data?.payment?.screenshotUrl) {
    created.files.push(path.join(uploadsDir, pay.data.payment.screenshotUrl.replace(/^\/uploads\//, '')));
  }

  const memberSummary = await call('GET', '/api/tenant/summary', { token: memberToken });
  check('member summary opens', 200, memberSummary.status, JSON.stringify(memberSummary.data));
  check('member sees waiting marker', true, Boolean(memberSummary.data?.currentRent?.submittedAt));
  check('member rent is still pending', false, memberSummary.data?.currentRent?.status === 'Paid');

  /* ---------------- admin sees screenshot + approves ---------------- */
  list = await call('GET', `/api/admin/rent?period=${period}`, { token: adminToken });
  row = (list.data?.payments ?? []).find((item) => item.flatNumber === flatNumber);
  check('admin sees submittedAt', true, Boolean(row?.submittedAt));
  check('admin sees the screenshot', true, Boolean(row?.screenshotUrl));

  /* Payment Approvals screen data + CORS preflight for the upload. */
  const approvals = await call('GET', '/api/admin/rent/approvals', { token: adminToken });
  check('approvals endpoint opens', 200, approvals.status, JSON.stringify(approvals.data));
  const waiting = (approvals.data?.payments ?? []).find((item) => item.flatNumber === flatNumber);
  check('approvals list shows the flat', true, Boolean(waiting));
  check('approvals row has screenshot', true, Boolean(waiting?.screenshotUrl));
  check('approvals count is at least 1', true, (approvals.data?.count ?? 0) >= 1);
  check('approvals methods Cash Card UPI', 'Cash,Card,UPI', (approvals.data?.methods ?? []).join(','));

  const preflight = await fetch(`${BASE}/api/tenant/rent/${period}/pay`, {
    method: 'OPTIONS',
    headers: {
      origin: 'http://127.0.0.1:7357',
      'access-control-request-method': 'POST',
      'access-control-request-headers': 'content-type, x-payment-method, authorization',
    },
  });
  const allowed = preflight.headers.get('access-control-allow-headers') ?? '';
  check('CORS preflight allows x-payment-method', true, allowed.toLowerCase().includes('x-payment-method'));

  const approve = await call('PUT', `/api/admin/rent/${row.id}`, {
    token: adminToken,
    body: { status: 'Paid', method: 'UPI' },
  });
  check('admin approves payment', 200, approve.status, JSON.stringify(approve.data));
  check('approved rent is Paid', 'Paid', approve.data?.payment?.status);
  check('approved method is UPI', 'UPI', approve.data?.payment?.method);
  check('approved rent has paid date', true, Boolean(approve.data?.payment?.paidDate));
  check('approved rent has receipt', true, Boolean(approve.data?.payment?.receiptNo));
  check('screenshot is kept after approval', true, Boolean(approve.data?.payment?.screenshotUrl));

  /* Next month's bill is created with its due date after payment. */
  const [yearNum, monthNum] = period.split('-').map(Number);
  const nextPeriod = new Date(Date.UTC(yearNum, monthNum, 1)).toISOString().slice(0, 7);
  const expectedDue = `${nextPeriod}-05`;
  check('next bill period', nextPeriod, approve.data?.nextBill?.period);
  check('next bill created', true, approve.data?.nextBill?.created === true);
  check('next bill due date', expectedDue, approve.data?.nextBill?.dueDate);

  const nextList = await call('GET', `/api/admin/rent?period=${nextPeriod}`, { token: adminToken });
  const nextRow = (nextList.data?.payments ?? []).find((item) => item.flatNumber === flatNumber);
  check('next month bill exists in panel list', true, Boolean(nextRow));
  check('next month bill is Pending', 'Pending', nextRow?.status);
  check('next month bill shows due date', expectedDue, nextRow?.dueDate);
  if (nextRow?.id) created.rents.push(nextRow.id);

  /* The flat's stored due date in the panel rolls to next month too. */
  const flatsAfter = await call('GET', '/api/admin/flats', { token: adminToken });
  const flatAfter = (flatsAfter.data?.flats ?? []).find((item) => item.flatNumber === flatNumber);
  check('stored due date rolled to next month', expectedDue, flatAfter?.dueDate);

  /* Approving the same bill again must not move the due date again. */
  const reapprove = await call('PUT', `/api/admin/rent/${row.id}`, {
    token: adminToken,
    body: { status: 'Paid', method: 'UPI' },
  });
  check('second approval still works', 200, reapprove.status, JSON.stringify(reapprove.data));
  const flatsAgain = await call('GET', '/api/admin/flats', { token: adminToken });
  const flatAgain = (flatsAgain.data?.flats ?? []).find((item) => item.flatNumber === flatNumber);
  check('due date does not roll twice', expectedDue, flatAgain?.dueDate);

  const approvalsAfter = await call('GET', '/api/admin/rent/approvals', { token: adminToken });
  const stillWaiting = (approvalsAfter.data?.payments ?? []).find((item) => item.flatNumber === flatNumber);
  check('approved payment leaves approvals list', false, Boolean(stillWaiting));

  const afterSummary = await call('GET', '/api/tenant/summary', { token: memberToken });
  check('member sees rent collected', 'Paid', afterSummary.data?.currentRent?.status);
  check('member sees the method', 'UPI', afterSummary.data?.currentRent?.method);
  check('member sees the receipt', true, Boolean(afterSummary.data?.currentRent?.receiptNo));

  /* ---------------- undo clears the waiting marker ---------------- */
  const undo = await call('PUT', `/api/admin/rent/${row.id}`, {
    token: adminToken,
    body: { status: 'Pending' },
  });
  check('admin undo works', 200, undo.status, JSON.stringify(undo.data));
  check('undo clears submittedAt', null, undo.data?.payment?.submittedAt ?? null);
  check('undo clears the screenshot', null, undo.data?.payment?.screenshotUrl ?? null);

  const resubmit = await call('POST', `/api/tenant/rent/${period}/pay`, {
    token: memberToken,
    headers: { 'content-type': 'image/png', 'x-payment-method': 'UPI' },
    raw: PNG,
  });
  check('member can submit again after undo', 200, resubmit.status, JSON.stringify(resubmit.data));
  if (resubmit.data?.payment?.screenshotUrl) {
    created.files.push(path.join(uploadsDir, resubmit.data.payment.screenshotUrl.replace(/^\/uploads\//, '')));
  }

  /* ---------------- cleanup ---------------- */
  await cleanup(adminToken);

  console.log(`\npassed: ${pass}   failed: ${failures.length}`);
  if (failures.length) {
    console.log('\nFailures:');
    for (const failure of failures) {
      console.log(`- ${failure.label}: got ${failure.actual}, want ${failure.expected} ${failure.note}`);
    }
    process.exitCode = 1;
  }
}

main().catch(async (error) => {
  console.error('\nTest crashed:', error);
  process.exitCode = 2;
});
