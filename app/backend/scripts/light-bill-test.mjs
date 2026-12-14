#!/usr/bin/env node
/**
 * Light bill upload + approval test.
 *
 *   BASE=http://127.0.0.1:4109 node scripts/light-bill-test.mjs
 *
 * Staff (caretaker) uploads the electricity bill photo, the owner's
 * and admin's Light Bills list shows it, approval flips its status,
 * and reject/delete removes it. Run against a throwaway server:
 *   PORT=4109 DB_PATH=%TEMP%\sadguru-light-test.db node src/server.js
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const BASE = (process.env.BASE || 'http://127.0.0.1:4109').replace(/\/+$/, '');
const failures = [];
let pass = 0;
const createdFiles = [];
const createdIds = [];

const here = path.dirname(fileURLToPath(import.meta.url));
const uploadsDir = path.join(here, '..', 'data', 'uploads');

function check(label, expected, actual, note = '') {
  if (String(expected) === String(actual)) {
    pass += 1;
    console.log(`ok   ${label.padEnd(52)} ${actual}`);
  } else {
    failures.push({ label, expected, actual, note });
    console.log(`FAIL ${label.padEnd(52)} got ${actual} want ${expected} ${note}`);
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

async function cleanup(adminToken) {
  for (const id of createdIds) {
    await call('DELETE', `/api/admin/light-bills/${id}`, { token: adminToken }).catch(() => {});
  }
  for (const file of createdFiles) {
    try { fs.unlinkSync(file); } catch { /* already gone */ }
  }
}

async function main() {
  console.log(`Light bill test against ${BASE}\n`);

  const admin = await login('admin@sadguru.local', 'Admin@123');
  check('admin login', 200, admin.status, JSON.stringify(admin.data));
  const adminToken = admin.data?.token;

  const owner = await login('owner@sadguru.local', 'Owner@123');
  check('owner login', 200, owner.status, JSON.stringify(owner.data));
  const ownerToken = owner.data?.token;
  check('owner role', 'owner', owner.data?.user?.role);

  const staff = await login('caretaker@sadguru.local', 'Care@123');
  check('staff login', 200, staff.status, JSON.stringify(staff.data));
  const staffToken = staff.data?.token;
  if (!adminToken || !ownerToken || !staffToken) throw new Error('Missing demo login');

  const member = await login('faraz@sadguru.local', 'Tenant@123');
  const memberToken = member.data?.token;

  /* Tenant cannot upload a light bill. */
  const forbidden = await call('POST', '/api/caretaker/light-bill', {
    token: memberToken,
    headers: { 'content-type': 'image/png' },
    raw: PNG,
  });
  check('member upload is forbidden', 403, forbidden.status);

  /* Staff uploads the light bill photo. */
  const upload = await call('POST', '/api/caretaker/light-bill?note=Dec%20bill', {
    token: staffToken,
    headers: { 'content-type': 'image/png' },
    raw: PNG,
  });
  check('staff uploads light bill', 201, upload.status, JSON.stringify(upload.data));
  check('upload starts Pending', 'Pending', upload.data?.lightBill?.status);
  check('upload keeps the note', 'Dec bill', upload.data?.lightBill?.note);
  check('upload has imageUrl', true, Boolean(upload.data?.lightBill?.imageUrl));
  const firstId = upload.data?.lightBill?.id;
  if (firstId) createdIds.push(firstId);
  if (upload.data?.lightBill?.imageUrl) {
    createdFiles.push(path.join(uploadsDir, upload.data.lightBill.imageUrl.replace(/^\/uploads\//, '')));
  }

  const mine = await call('GET', '/api/caretaker/light-bills', { token: staffToken });
  check('staff list opens', 200, mine.status);
  check('staff sees own upload', true,
    (mine.data?.lightBills ?? []).some((row) => row.id === firstId));

  /* Owner sees it in the Light Bills module and approves it. */
  const ownerList = await call('GET', '/api/admin/light-bills', { token: ownerToken });
  check('owner light bills open', 200, ownerList.status, JSON.stringify(ownerList.data).slice(0, 160));
  const seenByOwner = (ownerList.data?.lightBills ?? []).find((row) => row.id === firstId);
  check('owner sees the upload', true, Boolean(seenByOwner));
  check('owner pending count includes it', true, (ownerList.data?.pending ?? 0) >= 1);

  const approve = await call('PUT', `/api/admin/light-bills/${firstId}`, {
    token: ownerToken,
    body: { status: 'Approved' },
  });
  check('owner approves', 200, approve.status, JSON.stringify(approve.data));
  check('status is Approved', 'Approved', approve.data?.lightBill?.status);

  const mineAfter = await call('GET', '/api/caretaker/light-bills', { token: staffToken });
  const approvedRow = (mineAfter.data?.lightBills ?? []).find((row) => row.id === firstId);
  check('staff sees Approved', 'Approved', approvedRow?.status);

  const staffDeleteApproved = await call('DELETE', `/api/caretaker/light-bills/${firstId}`, {
    token: staffToken,
  });
  check('staff cannot delete approved upload', 400, staffDeleteApproved.status);

  /* Second upload: admin rejects it by deleting. */
  const upload2 = await call('POST', '/api/caretaker/light-bill', {
    token: staffToken,
    headers: { 'content-type': 'image/png' },
    raw: PNG,
  });
  const secondId = upload2.data?.lightBill?.id;
  if (secondId) createdIds.push(secondId);
  if (upload2.data?.lightBill?.imageUrl) {
    createdFiles.push(path.join(uploadsDir, upload2.data.lightBill.imageUrl.replace(/^\/uploads\//, '')));
  }
  check('second upload created', 201, upload2.status);

  const removed = await call('DELETE', `/api/admin/light-bills/${secondId}`, { token: adminToken });
  check('admin deletes rejected upload', 200, removed.status);
  const afterRemove = await call('GET', '/api/admin/light-bills', { token: adminToken });
  check('removed upload is gone', false,
    (afterRemove.data?.lightBills ?? []).some((row) => row.id === secondId));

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

main().catch((error) => {
  console.error('\nTest crashed:', error);
  process.exitCode = 2;
});
