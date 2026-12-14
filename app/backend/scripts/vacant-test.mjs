#!/usr/bin/env node
/**
 * Vacant flats module + notifications test.
 *
 *   BASE=http://127.0.0.1:4111 node scripts/vacant-test.mjs
 *
 * A flat that becomes vacant broadcasts a notification to staff and
 * flat members only. Only admin/owner can read the flats list or
 * send the manual "notify" request. Run against a throwaway server:
 *   PORT=4111 DB_PATH=%TEMP%\sadguru-vacant-test.db node src/server.js
 */

const BASE = (process.env.BASE || 'http://127.0.0.1:4111').replace(/\/+$/, '');
const failures = [];
let pass = 0;
const stamp = Date.now().toString(36);
const createdFlats = [];

function check(label, expected, actual, note = '') {
  if (String(expected) === String(actual)) {
    pass += 1;
    console.log(`ok   ${label.padEnd(56)} ${actual}`);
  } else {
    failures.push({ label, expected, actual, note });
    console.log(`FAIL ${label.padEnd(56)} got ${actual} want ${expected} ${note}`);
  }
}

async function call(method, urlPath, { token, body } = {}) {
  const headers = { accept: 'application/json' };
  if (body !== undefined) headers['content-type'] = 'application/json';
  if (token) headers.authorization = `Bearer ${token}`;
  const response = await fetch(`${BASE}${urlPath}`, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await response.text();
  let data = {};
  try { data = text ? JSON.parse(text) : {}; } catch { data = { raw: text }; }
  return { status: response.status, data };
}

const login = (email, password) =>
  call('POST', '/api/auth/login', { body: { email, password } });

const vacantFor = (result, flatNumber) =>
  (result.data?.notifications ?? []).filter(
    (row) => row.type === 'vacant_flat' && (row.body ?? '').includes(`Flat ${flatNumber}`),
  );

async function main() {
  console.log(`Vacant flats test against ${BASE}\n`);

  const tokens = {};
  for (const [name, email, password] of [
    ['admin', 'admin@sadguru.local', 'Admin@123'],
    ['owner', 'owner@sadguru.local', 'Owner@123'],
    ['staff', 'caretaker@sadguru.local', 'Care@123'],
    ['member', 'faraz@sadguru.local', 'Tenant@123'],
  ]) {
    const result = await login(email, password);
    check(`${name} login`, 200, result.status);
    tokens[name] = result.data?.token;
  }
  const { admin, owner, staff, member } = tokens;
  if (!admin || !owner || !staff || !member) throw new Error('Missing demo login');

  /* Only admin + owner can read the flats list (403 for others). */
  check('owner can list flats', 200, (await call('GET', '/api/admin/flats', { token: owner })).status);
  check('member cannot list flats', 403, (await call('GET', '/api/admin/flats', { token: member })).status);
  check('staff cannot list flats', 403, (await call('GET', '/api/admin/flats', { token: staff })).status);

  /* A flat created as Vacant broadcasts to staff + members only. */
  const vacantNo = `V${stamp.slice(-4)}`.toUpperCase();
  const created = await call('POST', '/api/admin/flats', {
    token: admin,
    body: {
      flatNumber: vacantNo,
      flatType: '2 BHK',
      status: 'Vacant',
      monthlyRent: 15000,
      securityDeposit: 30000,
    },
  });
  check('vacant flat created', 201, created.status, JSON.stringify(created.data));
  const vacantId = created.data?.flat?.id;
  if (vacantId) createdFlats.push(vacantId);

  const staffList = await call('GET', '/api/notifications', { token: staff });
  check('staff gets vacant_flat', true, vacantFor(staffList, vacantNo).length >= 1);
  const memberList = await call('GET', '/api/notifications', { token: member });
  check('member gets vacant_flat', true, vacantFor(memberList, vacantNo).length >= 1);
  const ownerList = await call('GET', '/api/notifications', { token: owner });
  check('owner does NOT get vacant_flat', 0, vacantFor(ownerList, vacantNo).length);
  const bodyText = vacantFor(memberList, vacantNo)[0]?.body ?? '';
  check('body is only the flat number', `Flat ${vacantNo}`, bodyText);
  check('body has no rent/deposit', false, bodyText.includes('15000') || bodyText.includes('30000'));
  check('title is flat available', 'Flat available for rent',
    vacantFor(memberList, vacantNo)[0]?.title);

  /* Manual re-notify from owner login. */
  const beforeManual = vacantFor(memberList, vacantNo).length;
  const manual = await call('POST', `/api/admin/flats/${vacantId}/notify-vacant`, {
    token: owner,
    body: {},
  });
  check('owner manual notify works', 200, manual.status, JSON.stringify(manual.data));
  const memberAfterManual = await call('GET', '/api/notifications', { token: member });
  check('manual notify adds another', true,
    vacantFor(memberAfterManual, vacantNo).length === beforeManual + 1);

  /* Member cannot send the manual notify. */
  const memberNotify = await call('POST', `/api/admin/flats/${vacantId}/notify-vacant`, {
    token: member,
    body: {},
  });
  check('member manual notify forbidden', 403, memberNotify.status);

  /* Active flat becoming vacant broadcasts too. */
  const activeNo = `A${stamp.slice(-4)}`.toUpperCase();
  const active = await call('POST', '/api/admin/flats', {
    token: owner,
    body: {
      flatNumber: activeNo,
      flatType: '1 BHK',
      status: 'Active',
      monthlyRent: 9000,
      securityDeposit: 18000,
    },
  });
  check('active flat created by owner', 201, active.status);
  const activeId = active.data?.flat?.id;
  if (activeId) createdFlats.push(activeId);

  const memberBeforeVacate = await call('GET', '/api/notifications', { token: member });
  check('no notification while active', 0, vacantFor(memberBeforeVacate, activeNo).length);

  const vacated = await call('PUT', `/api/admin/flats/${activeId}`, {
    token: admin,
    body: { status: 'Vacant' },
  });
  check('flat set vacant', 200, vacated.status, JSON.stringify(vacated.data));
  const staffAfter = await call('GET', '/api/notifications', { token: staff });
  check('staff notified on becoming vacant', true, vacantFor(staffAfter, activeNo).length >= 1);

  /* Manual notify on a non-vacant flat is refused. */
  const active2No = `B${stamp.slice(-4)}`.toUpperCase();
  const active2 = await call('POST', '/api/admin/flats', {
    token: admin,
    body: { flatNumber: active2No, flatType: '1 BHK', status: 'Active', monthlyRent: 8000, securityDeposit: 16000 },
  });
  const active2Id = active2.data?.flat?.id;
  if (active2Id) createdFlats.push(active2Id);
  const badNotify = await call('POST', `/api/admin/flats/${active2Id}/notify-vacant`, {
    token: admin,
    body: {},
  });
  check('notify on occupied flat refused', 400, badNotify.status);

  for (const id of createdFlats) {
    await call('DELETE', `/api/admin/flats/${id}`, { token: admin }).catch(() => {});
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
