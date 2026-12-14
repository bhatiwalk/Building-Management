#!/usr/bin/env node
/**
 * Notification shade test (all three logins).
 *
 *   BASE=http://127.0.0.1:4110 node scripts/notifications-test.mjs
 *
 * Covers: member rent-due reminder (with days), complaint created and
 * status updates, notice broadcast, rent screenshot submit/approve,
 * light bill submit/approve, leaving request submit/decision, and
 * mark-all-read. Run against a throwaway server:
 *   PORT=4110 DB_PATH=%TEMP%\sadguru-notif-test.db node src/server.js
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const BASE = (process.env.BASE || 'http://127.0.0.1:4110').replace(/\/+$/, '');
const failures = [];
let pass = 0;
const files = [];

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

const PNG = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jX8sAAAAASUVORK5CYII=',
  'base64',
);

const hasType = (result, type) =>
  (result.data?.notifications ?? []).some((row) => row.type === type);

async function main() {
  console.log(`Notifications test against ${BASE}\n`);

  const period = new Date().toISOString().slice(0, 7);
  const [yearNum, monthNum] = period.split('-').map(Number);
  const leavingDate = new Date(Date.UTC(yearNum, monthNum + 1, 15)).toISOString().slice(0, 10);

  const tokens = {};
  for (const [name, email, password] of [
    ['admin', 'admin@sadguru.local', 'Admin@123'],
    ['owner', 'owner@sadguru.local', 'Owner@123'],
    ['staff', 'caretaker@sadguru.local', 'Care@123'],
    ['member', 'faraz@sadguru.local', 'Tenant@123'],
  ]) {
    const result = await login(email, password);
    check(`${name} login`, 200, result.status, JSON.stringify(result.data));
    tokens[name] = result.data?.token;
  }
  const { admin, owner, staff, member } = tokens;
  if (!admin || !owner || !staff || !member) throw new Error('Missing demo login');

  /* Flat 303 gets an early-month due date so the reminder can fire. */
  await call('PUT', '/api/admin/rent-due-dates', {
    token: admin,
    body: { dueDates: [{ flatNumber: '303', dueDate: `${period}-02` }] },
  });
  await call('POST', '/api/admin/rent/generate', { token: admin, body: { period } });

  const memberBase = await call('GET', '/api/notifications', { token: member });
  check('member notifications open', 200, memberBase.status);
  check('member gets rent due reminder', true, hasType(memberBase, 'rent_due'));
  const due = (memberBase.data?.notifications ?? []).find((row) => row.type === 'rent_due');
  check('due title mentions days/overdue', true, /due|overdue/i.test(due?.title ?? ''));

  /* Complaint created by member -> staff + owner notified. */
  const complaint = await call('POST', '/api/tenant/complaints', {
    token: member,
    body: { category: 'Plumbing', priority: 'High', description: 'Notif test leak' },
  });
  check('member creates complaint', 201, complaint.status, JSON.stringify(complaint.data));
  const complaintId = complaint.data?.complaint?.id;

  const staffNotif = await call('GET', '/api/notifications', { token: staff });
  check('staff gets complaint_created', true, hasType(staffNotif, 'complaint_created'));
  const ownerNotif = await call('GET', '/api/notifications', { token: owner });
  check('owner gets complaint_created', true, hasType(ownerNotif, 'complaint_created'));

  /* Staff changes status -> member notified. */
  const statusUpdate = await call('PUT', `/api/caretaker/complaints/${complaintId}`, {
    token: staff,
    body: { status: 'In Progress' },
  });
  check('staff sets complaint status', 200, statusUpdate.status);
  const memberAfterStatus = await call('GET', '/api/notifications', { token: member });
  const statusRow = (memberAfterStatus.data?.notifications ?? []).find(
    (row) => row.type === 'complaint_status',
  );
  check('member gets complaint_status', true, Boolean(statusRow));
  check('status body names In Progress', true, (statusRow?.body ?? '').includes('In Progress'));

  /* Notice broadcast: everyone except the creator. */
  const noticeTitle = `Notif test notice ${Date.now()}`;
  const notice = await call('POST', '/api/admin/notices', {
    token: admin,
    body: { title: noticeTitle, content: 'Please read this notice', isPinned: false },
  });
  check('admin posts notice', 201, notice.status);
  for (const [name, token] of [['member', member], ['staff', staff], ['owner', owner]]) {
    const list = await call('GET', '/api/notifications', { token });
    check(`${name} gets notice_created`, true, hasType(list, 'notice_created'));
  }
  const adminList = await call('GET', '/api/notifications', { token: admin });
  const adminHasNotice = (adminList.data?.notifications ?? []).some(
    (row) => row.type === 'notice_created' && row.title === noticeTitle,
  );
  check('creator does not get own notice', false, adminHasNotice);

  /* Rent screenshot submitted -> owner notified; approve -> member notified. */
  const pay = await call('POST', `/api/tenant/rent/${period}/pay`, {
    token: member,
    headers: { 'content-type': 'image/png', 'x-payment-method': 'UPI' },
    raw: PNG,
  });
  check('member submits rent screenshot', 200, pay.status, JSON.stringify(pay.data));
  if (pay.data?.payment?.screenshotUrl) {
    files.push(path.join(uploadsDir, pay.data.payment.screenshotUrl.replace(/^\/uploads\//, '')));
  }
  const ownerAfterPay = await call('GET', '/api/notifications', { token: owner });
  check('owner gets rent_submitted', true, hasType(ownerAfterPay, 'rent_submitted'));

  const rentList = await call('GET', `/api/admin/rent?period=${period}`, { token: admin });
  const bill = (rentList.data?.payments ?? []).find((row) => row.flatNumber === '303');
  const approve = await call('PUT', `/api/admin/rent/${bill.id}`, {
    token: admin,
    body: { status: 'Paid', method: 'UPI' },
  });
  check('admin approves rent', 200, approve.status);
  const memberAfterApprove = await call('GET', '/api/notifications', { token: member });
  check('member gets rent_approved', true, hasType(memberAfterApprove, 'rent_approved'));

  /* Light bill: staff uploads -> owner notified; approve -> staff notified. */
  const light = await call('POST', '/api/caretaker/light-bill?note=Test%20bill', {
    token: staff,
    headers: { 'content-type': 'image/png' },
    raw: PNG,
  });
  check('staff uploads light bill', 201, light.status);
  const lightId = light.data?.lightBill?.id;
  if (light.data?.lightBill?.imageUrl) {
    files.push(path.join(uploadsDir, light.data.lightBill.imageUrl.replace(/^\/uploads\//, '')));
  }
  const ownerAfterLight = await call('GET', '/api/notifications', { token: owner });
  check('owner gets lightbill_submitted', true, hasType(ownerAfterLight, 'lightbill_submitted'));

  await call('PUT', `/api/admin/light-bills/${lightId}`, {
    token: owner,
    body: { status: 'Approved' },
  });
  const staffAfterLight = await call('GET', '/api/notifications', { token: staff });
  check('staff gets lightbill_approved', true, hasType(staffAfterLight, 'lightbill_approved'));
  await call('DELETE', `/api/admin/light-bills/${lightId}`, { token: admin });

  /* Leaving request -> owner notified; decision -> member notified. */
  const leaving = await call('POST', '/api/tenant/leaving', {
    token: member,
    body: { leavingDate, reason: 'Notif test leaving', phone: '9876500000' },
  });
  check('member submits leaving', 201, leaving.status, JSON.stringify(leaving.data));
  const ownerAfterLeaving = await call('GET', '/api/notifications', { token: owner });
  check('owner gets leaving_submitted', true, hasType(ownerAfterLeaving, 'leaving_submitted'));

  const leavingList = await call('GET', '/api/admin/leaving', { token: admin });
  const requestRow = (leavingList.data?.leaving ?? []).find((row) => row.flatNumber === '303');
  const decision = await call('PUT', `/api/admin/leaving/${requestRow.id}`, {
    token: admin,
    body: { status: 'Approved' },
  });
  check('admin decides leaving', 200, decision.status);
  const memberAfterLeaving = await call('GET', '/api/notifications', { token: member });
  check('member gets leaving_status', true, hasType(memberAfterLeaving, 'leaving_status'));

  /* Mark all read clears the stored unread count. */
  const before = (await call('GET', '/api/notifications', { token: staff })).data?.unreadCount ?? 0;
  check('staff has unread before read-all', true, before > 0);
  const readAll = await call('POST', '/api/notifications/read-all', { token: staff, body: {} });
  check('staff marks all read', 200, readAll.status);
  check('unread clears to 0', 0, readAll.data?.unreadCount);

  for (const file of files) {
    try { fs.unlinkSync(file); } catch { /* already gone */ }
  }

  console.log(`\npassed: ${pass}   failed: ${failures.length}`);
  if (failures.length) {
    console.log('\nFailures:');
    for (const failure of failures) {
      console.log(`- ${failure.label}: got ${failure.actual}, want ${failure.expected} ${failure.note}`);
    }
    process.exitCode = 1;
  }
}

main().catch((error) => {
  console.error('\nTest crashed:', error);
  process.exitCode = 2;
});
