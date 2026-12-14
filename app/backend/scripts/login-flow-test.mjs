#!/usr/bin/env node
/**
 * End-to-end login test for every access type.
 *
 *   BASE=http://127.0.0.1:4100 node scripts/login-flow-test.mjs
 *
 * It covers:
 *   - demo logins for admin / flat member / caretaker / owner
 *   - a new member self-registration -> admin approval -> login
 *   - a flat member created in the admin panel (Pending) -> approval -> login
 *   - a staff (caretaker) login created in the admin panel -> login
 *   - an owner login created in the admin panel (Pending) -> approval -> login
 *   - wrong app, wrong password, blocked login and role permissions
 *   - cleanup of every row the test created
 *
 * Use DEMO=0 when the database has no demo users.
 */

const BASE = (process.env.BASE || 'http://127.0.0.1:4100').replace(/\/+$/, '');
const DEMO = process.env.DEMO !== '0';
const stamp = Date.now().toString(36);
const PASSWORD = 'Test@12345';
const created = { users: [], tenants: [], staff: [], flats: [] };
const failures = [];
let pass = 0;

function check(label, expected, actual, note = '') {
  if (String(expected) === String(actual)) {
    pass += 1;
    console.log(`ok   ${label.padEnd(52)} ${actual}`);
  } else {
    failures.push({ label, expected, actual, note });
    console.log(`FAIL ${label.padEnd(52)} got ${actual} want ${expected} ${note}`);
  }
}

async function call(method, path, { token, body } = {}) {
  const headers = { accept: 'application/json' };
  if (body !== undefined) headers['content-type'] = 'application/json';
  if (token) headers.authorization = `Bearer ${token}`;
  const response = await fetch(`${BASE}${path}`, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await response.text();
  let data = {};
  try { data = text ? JSON.parse(text) : {}; } catch { data = { raw: text }; }
  return { status: response.status, data };
}

const login = (path, email, password) => call('POST', path, { body: { email, password } });

async function expectLogin(label, path, email, password, status = 200, role = null) {
  const result = await login(path, email, password);
  check(label, status, result.status, result.status !== status ? JSON.stringify(result.data) : '');
  if (status === 200 && role) {
    check(`${label} -> role ${role}`, role, result.data?.user?.role);
    check(`${label} -> token`, true, Boolean(result.data?.token));
  }
  return result;
}

async function main() {
  console.log(`Login flow test against ${BASE}\n`);

  /* ---------------- demo logins ---------------- */
  let adminToken = '';
  if (DEMO) {
    const admin = await expectLogin('demo admin login', '/api/auth/admin/login',
      'admin@sadguru.local', 'Admin@123', 200, 'admin');
    adminToken = admin.data?.token ?? '';

    await expectLogin('demo flat member login', '/api/auth/tenant/login',
      'faraz@sadguru.local', 'Tenant@123', 200, 'tenant');
    await expectLogin('demo caretaker login', '/api/auth/caretaker/login',
      'caretaker@sadguru.local', 'Care@123', 200, 'caretaker');
    await expectLogin('demo owner login', '/api/auth/owner/login',
      'owner@sadguru.local', 'Owner@123', 200, 'owner');

    // One login endpoint for every app still reports the right role.
    const any = await expectLogin('demo member generic login', '/api/auth/login',
      'faraz@sadguru.local', 'Tenant@123', 200, 'tenant');
    // The owner logs into the admin panel through the same generic login.
    await expectLogin('demo owner panel login (generic)', '/api/auth/login',
      'owner@sadguru.local', 'Owner@123', 200, 'owner');
    if (any.data?.token) {
      const me = await call('GET', '/api/auth/me', { token: any.data.token });
      check('GET /api/auth/me', 200, me.status);
      check('/api/auth/me role', 'tenant', me.data?.user?.role);
    }
  }

  if (!adminToken) {
    const admin = await login('/api/auth/admin/login', 'admin@sadguru.local', 'Admin@123');
    adminToken = admin.data?.token ?? '';
  }
  check('admin token for the panel', true, Boolean(adminToken));
  if (!adminToken) throw new Error('Cannot continue without an admin login');

  const AUTH = { token: adminToken };

  async function createViaPanel(fullName, email, role, extra = {}) {
    const result = await call('POST', '/api/admin/users', {
      token: adminToken,
      body: { fullName, email, role, phone: '9876500000', password: PASSWORD, ...extra },
    });
    const id = result.data?.user?.id;
    if (id) created.users.push({ id, role });
    return { ...result, id };
  }

  /* ---------------- wrong input ---------------- */
  await expectLogin('wrong password refused', '/api/auth/tenant/login',
    DEMO ? 'faraz@sadguru.local' : 'nobody@sadguru.local', 'not-the-password', 401);
  await expectLogin('unknown email refused', '/api/auth/admin/login',
    `missing-${stamp}@sadguru.local`, PASSWORD, 401);

  /* ---------------- self registration + approval ---------------- */
  const flats = await call('GET', '/api/public/flats');
  const flat = (flats.data?.flats ?? []).find((row) => row.status === 'Vacant');
  check('GET /api/public/flats', 200, flats.status);
  check('a vacant flat is available', true, Boolean(flat), flat ? '' : '(add a vacant flat)');

  if (flat) {
    const regEmail = `selfmember.${stamp}@sadguru.local`;
    const reg = await call('POST', '/api/auth/register', {
      body: {
        fullName: `Self Member ${stamp}`,
        email: regEmail,
        phone: '9876511111',
        password: PASSWORD,
        flatNumber: flat.flatNumber,
        members: '2',
      },
    });
    check('self registration returns 201', 201, reg.status, JSON.stringify(reg.data));
    const regId = reg.data?.user?.id;
    check('self registration status Pending', 'Pending', reg.data?.user?.status);

    await expectLogin('pending member cannot log in', '/api/auth/tenant/login',
      regEmail, PASSWORD, 401);

    if (regId) {
      const approved = await call('POST', `/api/admin/users/${regId}/approve`, AUTH);
      check('panel approves self registration', 200, approved.status, JSON.stringify(approved.data));
      check('approved member status Active', 'Active', approved.data?.user?.status);
      await expectLogin('approved member can log in', '/api/auth/tenant/login',
        regEmail, PASSWORD, 200, 'tenant');
      created.tenants.push(regId);
    }
  }

  /* ---------------- panel-created flat member ---------------- */
  const memberEmail = `panelmember.${stamp}@sadguru.local`;
  const member = await createViaPanel(`Panel Member ${stamp}`, memberEmail, 'tenant', {
    status: 'Pending',
    flatNumber: flat?.flatNumber ?? undefined,
  });
  check('panel creates flat member', 201, member.status, JSON.stringify(member.data));
  check('panel member starts Pending', 'Pending', member.data?.user?.status);
  await expectLogin('panel member pending is refused', '/api/auth/tenant/login',
    memberEmail, PASSWORD, 401);
  if (member.id) {
    const approved = await call('POST', `/api/admin/users/${member.id}/approve`, AUTH);
    check('panel approves flat member', 200, approved.status, JSON.stringify(approved.data));
    await expectLogin('panel member can log in', '/api/auth/tenant/login',
      memberEmail, PASSWORD, 200, 'tenant');
    const token = (await login('/api/auth/tenant/login', memberEmail, PASSWORD)).data?.token;
    const summary = await call('GET', '/api/tenant/summary', { token });
    check('panel member opens member app', 200, summary.status, JSON.stringify(summary.data));
    const me = await call('GET', '/api/auth/me', { token });
    check('panel member /me', 'tenant', me.data?.user?.role);
  }

  /* ---------------- rejecting pending logins ---------------- */
  const rejectFlatResult = await call('POST', '/api/admin/flats', {
    token: adminToken,
    body: { flatNumber: `7${stamp.slice(-2)}`, flatType: '2 BHK', status: 'Vacant', monthlyRent: 10000 },
  });
  const rejectFlatNumber = rejectFlatResult.data?.flat?.flatNumber;
  if (rejectFlatResult.data?.flat?.id) created.flats.push(rejectFlatResult.data.flat.id);
  check('test flat for rejection flow', 201, rejectFlatResult.status, JSON.stringify(rejectFlatResult.data));

  if (rejectFlatNumber) {
    const rejectEmail = `rejectmember.${stamp}@sadguru.local`;
    const rejectMember = await createViaPanel(`Reject Member ${stamp}`, rejectEmail, 'tenant', {
      status: 'Pending',
      flatNumber: rejectFlatNumber,
    });
    check('panel creates pending member on test flat', 201, rejectMember.status, JSON.stringify(rejectMember.data));
    const rejected = await call('POST', `/api/admin/users/${rejectMember.id}/reject`, AUTH);
    check('panel rejects pending flat member', 200, rejected.status, JSON.stringify(rejected.data));
    created.users = created.users.filter((entry) => entry.id !== rejectMember.id);

    const flatAfter = (await call('GET', '/api/admin/flats', AUTH)).data?.flats
      ?.find((row) => row.flatNumber === rejectFlatNumber);
    check('rejected member is removed from the flat', null, flatAfter?.tenantName ?? null);
    check('rejected flat is vacant again', 'Vacant', flatAfter?.status);
    await expectLogin('rejected member cannot log in', '/api/auth/tenant/login',
      rejectEmail, PASSWORD, 401);
  }

  const rejectOwnerEmail = `rejectowner.${stamp}@sadguru.local`;
  const rejectOwner = await createViaPanel(`Reject Owner ${stamp}`, rejectOwnerEmail, 'owner', { status: 'Pending' });
  const rejectedOwner = await call('POST', `/api/admin/users/${rejectOwner.id}/reject`, AUTH);
  check('panel rejects pending owner', 200, rejectedOwner.status, JSON.stringify(rejectedOwner.data));
  created.users = created.users.filter((entry) => entry.id !== rejectOwner.id);
  await expectLogin('rejected owner cannot log in', '/api/auth/owner/login',
    rejectOwnerEmail, PASSWORD, 401);

  const rejectStaffName = `Reject Staff ${stamp}`;
  const rejectStaffEmail = `rejectstaff.${stamp}@sadguru.local`;
  const rejectStaff = await createViaPanel(rejectStaffName, rejectStaffEmail, 'caretaker', {
    status: 'Pending',
    staffRole: 'Watchman',
  });
  const rejectedStaff = await call('POST', `/api/admin/users/${rejectStaff.id}/reject`, AUTH);
  check('panel rejects pending staff', 200, rejectedStaff.status, JSON.stringify(rejectedStaff.data));
  created.users = created.users.filter((entry) => entry.id !== rejectStaff.id);
  await expectLogin('rejected staff cannot log in', '/api/auth/caretaker/login',
    rejectStaffEmail, PASSWORD, 401);
  const staffList = (await call('GET', '/api/admin/staff', AUTH)).data?.staff ?? [];
  const orphan = staffList.find((row) => row.name === rejectStaffName);
  check('rejected staff login is detached from staff row', null, orphan?.loginId ?? null);
  if (orphan) created.staff.push(orphan.id);

  /* ---------------- panel-created staff / caretaker ---------------- */
  const staffEmail = `panelstaff.${stamp}@sadguru.local`;
  const staff = await call('POST', '/api/admin/staff', {
    token: adminToken,
    body: {
      name: `Panel Staff ${stamp}`,
      role: 'Cleaner',
      phone: '9876522222',
      monthlySalary: 9000,
      employmentType: 'PartTime',
      email: staffEmail,
      password: PASSWORD,
    },
  });
  const staffId = staff.data?.staff?.id;
  check('panel creates staff + login', 201, staff.status, JSON.stringify(staff.data));
  check('staff row has a login', true, Boolean(staff.data?.staff?.loginId));
  if (staffId) created.staff.push(staffId);
  await expectLogin('panel staff can log in', '/api/auth/caretaker/login',
    staffEmail, PASSWORD, 200, 'caretaker');
  const staffToken = (await login('/api/auth/caretaker/login', staffEmail, PASSWORD)).data?.token;
  const staffSummary = await call('GET', '/api/caretaker/summary', { token: staffToken });
  check('panel staff opens caretaker app', 200, staffSummary.status, JSON.stringify(staffSummary.data));

  // Same login created from the Users & Access page (Pending, then approve).
  const userStaffEmail = `panelstaff2.${stamp}@sadguru.local`;
  const userStaff = await createViaPanel(`Panel Staff 2 ${stamp}`, userStaffEmail, 'caretaker', {
    status: 'Pending',
    staffRole: 'Watchman',
  });
  check('panel creates caretaker login', 201, userStaff.status, JSON.stringify(userStaff.data));
  await expectLogin('caretaker login pending refused', '/api/auth/caretaker/login',
    userStaffEmail, PASSWORD, 401);
  if (userStaff.id) {
    const approved = await call('POST', `/api/admin/users/${userStaff.id}/approve`, AUTH);
    check('panel approves caretaker login', 200, approved.status, JSON.stringify(approved.data));
    await expectLogin('approved caretaker can log in', '/api/auth/caretaker/login',
      userStaffEmail, PASSWORD, 200, 'caretaker');
  }

  /* ---------------- panel-created owner ---------------- */
  const ownerEmail = `panelowner.${stamp}@sadguru.local`;
  const owner = await createViaPanel(`Panel Owner ${stamp}`, ownerEmail, 'owner', { status: 'Pending' });
  check('panel creates owner', 201, owner.status, JSON.stringify(owner.data));
  await expectLogin('owner pending is refused', '/api/auth/owner/login', ownerEmail, PASSWORD, 401);
  if (owner.id) {
    const approved = await call('POST', `/api/admin/users/${owner.id}/approve`, AUTH);
    check('panel approves owner', 200, approved.status, JSON.stringify(approved.data));
    await expectLogin('approved owner can log in', '/api/auth/owner/login',
      ownerEmail, PASSWORD, 200, 'owner');
    const ownerToken = (await login('/api/auth/owner/login', ownerEmail, PASSWORD)).data?.token;
    const ownerSummary = await call('GET', '/api/owner/summary', { token: ownerToken });
    check('panel owner opens owner app', 200, ownerSummary.status, JSON.stringify(ownerSummary.data));
  }

  /* ---------------- wrong app + permissions ---------------- */
  await expectLogin('member refused on caretaker app', '/api/auth/caretaker/login',
    memberEmail, PASSWORD, 401);
  await expectLogin('member refused on owner app', '/api/auth/owner/login',
    memberEmail, PASSWORD, 401);
  await expectLogin('member refused on admin app', '/api/auth/admin/login',
    memberEmail, PASSWORD, 401);
  await expectLogin('owner refused on admin app', '/api/auth/admin/login',
    ownerEmail, PASSWORD, 401);
  await expectLogin('admin refused on member app', '/api/auth/tenant/login',
    'admin@sadguru.local', 'Admin@123', 401);

  const memberToken = (await login('/api/auth/tenant/login', memberEmail, PASSWORD)).data?.token;
  const ownerToken = (await login('/api/auth/owner/login', ownerEmail, PASSWORD)).data?.token;
  const staffToken2 = (await login('/api/auth/caretaker/login', staffEmail, PASSWORD)).data?.token;

  check('member token on admin API is forbidden', 403,
    (await call('GET', '/api/admin/summary', { token: memberToken })).status);
  check('member token on owner API is forbidden', 403,
    (await call('GET', '/api/owner/summary', { token: memberToken })).status);
  check('owner token on member API is forbidden', 403,
    (await call('GET', '/api/tenant/summary', { token: ownerToken })).status);
  check('staff token on owner API is forbidden', 403,
    (await call('GET', '/api/owner/summary', { token: staffToken2 })).status);
  check('no token on admin API is unauthorized', 401,
    (await call('GET', '/api/admin/summary')).status);

  // The owner has the same full panel access as the admin.
  check('owner token opens admin summary', 200,
    (await call('GET', '/api/admin/summary', { token: ownerToken })).status);
  check('owner token opens rent approvals', 200,
    (await call('GET', '/api/admin/rent/approvals', { token: ownerToken })).status);

  /* ---------------- blocked login ---------------- */
  if (member.id) {
    const blocked = await call('POST', `/api/admin/users/${member.id}/toggle`, AUTH);
    check('panel blocks member login', 'Blocked', blocked.data?.user?.status);
    await expectLogin('blocked member cannot log in', '/api/auth/tenant/login',
      memberEmail, PASSWORD, 401);
    const unblocked = await call('POST', `/api/admin/users/${member.id}/toggle`, AUTH);
    check('panel unblocks member login', 'Active', unblocked.data?.user?.status);
    await expectLogin('unblocked member can log in', '/api/auth/tenant/login',
      memberEmail, PASSWORD, 200, 'tenant');
  }

  /* ---------------- email case / spaces ---------------- */
  const upper = await login('/api/auth/tenant/login', `  ${memberEmail.toUpperCase()}  `, PASSWORD);
  check('email is case-insensitive and trimmed', 200, upper.status, JSON.stringify(upper.data));

  /* ---------------- cleanup ---------------- */
  for (const entry of created.staff) {
    const removed = await call('DELETE', `/api/admin/staff/${entry}`, AUTH);
    check(`cleanup staff ${entry.slice(0, 6)}`, 200, removed.status);
  }
  for (const id of created.tenants) {
    const removed = await call('DELETE', `/api/admin/tenants/${id}`, AUTH);
    check(`cleanup tenant ${id.slice(0, 6)}`, 200, removed.status);
  }
  for (const entry of created.users) {
    const removed = await call('DELETE', `/api/admin/users/${entry.id}`, AUTH);
    check(`cleanup user ${entry.id.slice(0, 6)}`, 200, removed.status);
  }
  for (const id of created.flats) {
    const removed = await call('DELETE', `/api/admin/flats/${id}`, AUTH);
    check(`cleanup flat ${id.slice(0, 6)}`, 200, removed.status);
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
