/* Sadguru Building Management — admin panel.
   One file, no build step. Look matches microkernelbuildingmanagment.online
   (Bootstrap 5 + the site's own layout classes: sidebar, topbar, stat cards). */

const TOKEN_KEY = 'sadguru.admin.token';
const USER_KEY = 'sadguru.admin.user';

const state = { options: null, rows: {}, rentPeriod: '', approvalPeriod: '', reportPeriod: '', expensePeriod: '', waterTab: 'bills' };

/* ------------------------------- api ------------------------------- */

class ApiFail extends Error {
  constructor(message, status, details) {
    super(message);
    this.status = status;
    this.details = details;
  }
}

async function api(path, { method = 'GET', body } = {}) {
  const headers = { accept: 'application/json' };
  if (body !== undefined) headers['content-type'] = 'application/json';
  const token = localStorage.getItem(TOKEN_KEY);
  if (token) headers.authorization = `Bearer ${token}`;

  let response;
  try {
    response = await fetch(path, {
      method,
      headers,
      body: body === undefined ? undefined : JSON.stringify(body),
    });
  } catch {
    throw new ApiFail('Cannot reach the server. Check your connection.', 0);
  }

  const text = await response.text();
  const data = text ? JSON.parse(text) : {};

  if (!response.ok) {
    if (response.status === 401) {
      localStorage.removeItem(TOKEN_KEY);
      localStorage.removeItem(USER_KEY);
      location.replace('/admin/');
    }
    throw new ApiFail(data.error || 'Request failed', response.status, data.details);
  }
  return data;
}

/* ----------------------------- helpers ----------------------------- */

const esc = (value) =>
  String(value ?? '').replace(/[&<>"']/g, (c) => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  }[c]));

const money = (value) =>
  new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 0 })
    .format(Number(value || 0));

const today = () => new Date().toISOString().slice(0, 10);
const currentPeriod = () => new Date().toISOString().slice(0, 7);
const MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const periodLabelText = (period) => { const [y, m] = String(period || '').split('-').map(Number); return m ? `${MONTHS[m - 1]} ${y}` : period; };
const shortMonth = (value) => { if (!value) return '—'; const d = new Date(`${String(value).slice(0, 10)}T00:00:00`); return Number.isNaN(d.getTime()) ? value : d.toLocaleDateString('en-IN', { month: 'short', year: 'numeric' }); };
const monthYearHtml = (id, period) => { const [y, m] = String(period || currentPeriod()).split('-').map(Number); const years = [2024, 2025, 2026, 2027, 2028]; return `<div class="d-flex gap-2"><select class="form-select" id="${id}-month" style="width:150px">${MONTHS.map((name, i) => `<option value="${i + 1}" ${m === i + 1 ? 'selected' : ''}>${name}</option>`).join('')}</select><select class="form-select" id="${id}-year" style="width:100px">${years.map((yr) => `<option value="${yr}" ${y === yr ? 'selected' : ''}>${yr}</option>`).join('')}</select><button class="btn btn-primary" id="${id}-view" type="button">View</button></div>`; };
const readMonthYear = (id, fallback) => { const m = document.getElementById(`${id}-month`)?.value; const y = document.getElementById(`${id}-year`)?.value; return m && y ? `${y}-${String(m).padStart(2, '0')}` : fallback; };

const badgeClass = (value) => {
  const key = String(value ?? '').toLowerCase().replace(/[^a-z]+/g, '');
  const map = {
    paid: 'paid', active: 'active', closed: 'closed', inside: 'active',
    pending: 'pending', open: 'open', medium: 'pending', inprogress: 'progress', progress: 'progress',
    overdue: 'overdue', blocked: 'overdue', high: 'overdue', cancelled: 'overdue',
    vacant: 'vacant', low: 'vacant', nobill: 'vacant',
  };
  return `badge-status badge-${map[key] ?? 'info'}`;
};

function toast(message, bad = false) {
  const root = document.getElementById('toast-root');
  const node = document.createElement('div');
  node.className = `toast${bad ? ' bad' : ''}`;
  node.textContent = message;
  root.appendChild(node);
  setTimeout(() => node.remove(), 3200);
}

const user = () => {
  try {
    return JSON.parse(localStorage.getItem(USER_KEY) || 'null');
  } catch {
    return null;
  }
};

/* ---------------------------- resources ---------------------------- */

const RESOURCES = {
  flats: {
    title: 'Flats Management',
    sub: 'Tenant, rent, deposit all info',
    list: '/api/admin/flats',
    rowsKey: 'flats',
    create: '/api/admin/flats',
    update: (id) => `/api/admin/flats/${id}`,
    remove: (id) => `/api/admin/flats/${id}`,
    newLabel: 'Add Flat',
    stats: (s) => [
      ['Total Flats', s.total ?? 0],
      ['Occupied', s.occupied ?? 0],
      ['Vacant', s.vacant ?? 0],
      ['Monthly Income', money((s.monthlyIncome ?? 0))],
    ],
    columns: [
      { k: 'flatNumber', label: 'Flat No.', strong: true },
      { k: 'tenantName', label: 'Tenant' },
      { k: 'phone', label: 'Phone' },
      { k: 'monthlyRent', label: 'Rent/month', money: true },
      { k: 'securityDeposit', label: 'Deposit', money: true },
      { k: 'checkInDate', label: 'Check-in', value: (row) => shortMonth(row.checkInDate) },
      { k: 'dueDate', label: 'Rent Due', value: (row) => row.dueDate || '—' },
      { k: 'paymentQrSlot', label: 'Payment QR', value: (row) => row.paymentQrLabel ? `${row.paymentQrLabel}${row.paymentQrSlot ? '' : ' (Auto)'}` : '—' },
      { k: 'leaseEndDate', label: 'Lease End', value: (row) => shortMonth(row.leaseEndDate) },
      { k: 'status', label: 'Status', badge: true },
    ],
    fields: [
      { k: 'flatNumber', label: 'Flat number', required: true, placeholder: 'e.g. 304' },
      { k: 'flatType', label: 'Type', type: 'select', options: 'flatTypes' },
      { k: 'status', label: 'Status', type: 'select', options: 'flatStatus' },
      { k: 'tenantName', label: 'Tenant name' },
      { k: 'phone', label: 'Phone' },
      { k: 'aadharNumber', label: 'Aadhaar number' },
      { k: 'emergencyContact', label: 'Emergency contact' },
      { k: 'monthlyRent', label: 'Monthly rent (₹)', type: 'number' },
      { k: 'securityDeposit', label: 'Security deposit (₹)', type: 'number' },
      { k: 'checkInDate', label: 'Check-in date', type: 'date' },
      { k: 'leaseEndDate', label: 'Lease end date', type: 'date' },
      { k: 'dueDate', label: 'Rent due date', type: 'date', hint: 'The day is used for every month. Empty: no due date in the app.' },
      { k: 'paymentQrSlot', label: 'Payment QR for this flat', type: 'select', options: [{ value: '', label: 'Auto — half flats QR 1, half QR 2' }, { value: '1', label: 'QR 1' }, { value: '2', label: 'QR 2' }], hint: 'Which UPI QR this flat member sees. Auto splits the active flats half and half.' },
      { k: 'members', label: 'Family members', type: 'number' },
      { k: 'notes', label: 'Notes', type: 'textarea', full: true },
    ],
  },

  staff: {
    title: 'Staff Management',
    sub: 'Staff, salaries, attendance',
    list: '/api/admin/staff',
    rowsKey: 'staff',
    create: '/api/admin/staff',
    update: (id) => `/api/admin/staff/${id}`,
    remove: (id) => `/api/admin/staff/${id}`,
    newLabel: 'Add Staff',
    stats: (s, rows) => [
      ['Total Staff', rows.length],
      ['Monthly Payroll', money(rows.reduce((sum, r) => sum + (r.monthlySalary || 0), 0))],
      ['Salary Sheet', 'View →'],
    ],
    columns: [
      { k: 'name', label: 'Name', strong: true },
      { k: 'role', label: 'Role' },
      { k: 'phone', label: 'Phone' },
      { k: 'monthlySalary', label: 'Salary/month', money: true },
      { k: 'joinDate', label: 'Join Date' },
      { k: 'employmentType', label: 'Type' },
    ],
    fields: [
      { k: 'name', label: 'Full name', required: true },
      { k: 'role', label: 'Staff role', type: 'select', options: 'staffRoles' },
      { k: 'phone', label: 'Phone' },
      { k: 'aadharNumber', label: 'Aadhaar number' },
      { k: 'monthlySalary', label: 'Monthly salary (₹)', type: 'number' },
      { k: 'employmentType', label: 'Employment', type: 'select', options: 'employmentTypes' },
      { k: 'joinDate', label: 'Join date', type: 'date' },
      { k: 'address', label: 'Address' },
      { k: 'email', label: 'Staff app login (email)' },
      { k: 'password', label: 'Login password', type: 'password', hint: 'Needed for a new login. 8 characters or more.' },
      { k: 'isActive', label: 'Working now', type: 'checkbox' },
      { k: 'notes', label: 'Notes', type: 'textarea', full: true },
    ],
  },

  expenses: {
    title: 'Expense Entry',
    sub: 'All building expenses',
    listPeriod: true,
    list: '/api/admin/expenses',
    rowsKey: 'expenses',
    create: '/api/admin/expenses',
    update: (id) => `/api/admin/expenses/${id}`,
    remove: (id) => `/api/admin/expenses/${id}`,
    newLabel: 'Add Expense',
    stats: (s, rows) => [[`Total Expense (${new Date().toLocaleDateString('en-IN', { month: 'short' })})`, money(rows.reduce((sum, r) => sum + (r.amount || 0), 0))]],
    columns: [
      { k: 'expenseDate', label: 'Date', strong: true },
      { k: 'category', label: 'Category' },
      { k: 'description', label: 'Description' },
      { k: 'amount', label: 'Amount', money: true },
      { k: 'hasBill', label: 'Bill', value: (row) => (row.hasBill ? 'Yes' : 'No') },
    ],
    fields: [
      { k: 'expenseDate', label: 'Date', type: 'date', required: true },
      { k: 'category', label: 'Category', type: 'select', options: 'expenseCategories', required: true },
      { k: 'amount', label: 'Amount (₹)', type: 'number' },
      { k: 'description', label: 'Description', full: true },
      { k: 'hasBill', label: 'Has bill', type: 'checkbox' },
      { k: 'notes', label: 'Notes', type: 'textarea', full: true },
    ],
  },

  parking: {
    title: 'Parking Management',
    sub: 'Slot allocation & vehicle log',
    list: '/api/admin/parking',
    rowsKey: 'parking',
    create: '/api/admin/parking',
    update: (id) => `/api/admin/parking/${id}`,
    remove: (id) => `/api/admin/parking/${id}`,
    newLabel: 'Add Slot',
    stats: (s, rows) => [
      ['Total Slots', rows.length],
      ['Occupied', rows.filter((r) => r.vehicleNumber || r.ownerName).length],
      ['Available', rows.filter((r) => !r.vehicleNumber && !r.ownerName).length],
      ['Monthly Income', money(rows.reduce((sum, r) => sum + (r.monthlyCharge || 0), 0))],
    ],
    columns: [
      { k: 'slotNumber', label: 'Slot', strong: true },
      { k: 'location', label: 'Location' },
      { k: 'vehicleNumber', label: 'Vehicle No.' },
      { k: 'ownerName', label: 'Owner' },
      { k: 'flatNumber', label: 'Flat' },
      { k: 'monthlyCharge', label: 'Charge', money: true },
      { k: 'vehicleNumber2', label: 'Status', badge: true, value: (row) => (row.vehicleNumber || row.ownerName ? 'Occupied' : 'Available') },
    ],
    fields: [
      { k: 'slotNumber', label: 'Slot number', required: true, placeholder: 'P-01' },
      { k: 'location', label: 'Location' },
      { k: 'vehicleNumber', label: 'Vehicle number' },
      { k: 'ownerName', label: 'Owner name' },
      { k: 'flatNumber', label: 'Flat number' },
      { k: 'monthlyCharge', label: 'Monthly charge (₹)', type: 'number' },
      { k: 'allocatedDate', label: 'Allocated date', type: 'date' },
    ],
  },

  vendors: {
    title: 'Vendors & Suppliers',
    sub: 'Contractors, contracts, payment tracking',
    list: '/api/admin/vendors',
    rowsKey: 'vendors',
    create: '/api/admin/vendors',
    update: (id) => `/api/admin/vendors/${id}`,
    remove: (id) => `/api/admin/vendors/${id}`,
    newLabel: 'Add Vendor',
    stats: (s, rows) => [
      ['Total Vendors', rows.length],
      ['Active Contracts', rows.filter((r) => r.isActive).length],
      ['Contract Value (monthly)', money(rows.filter((r) => r.isActive).reduce((sum, r) => sum + (r.contractAmount || 0), 0))],
    ],
    columns: [
      { k: 'name', label: 'Name', strong: true },
      { k: 'category', label: 'Category' },
      { k: 'phone', label: 'Phone' },
      { k: 'contractAmount', label: 'Amount', money: true },
      { k: 'description', label: 'Description' },
      { k: 'isActive', label: 'Status', badge: true, value: (row) => (row.isActive ? 'Active' : 'Inactive') },
    ],
    fields: [
      { k: 'name', label: 'Vendor name', required: true },
      { k: 'category', label: 'Category', placeholder: 'Lift, cleaning, water…' },
      { k: 'phone', label: 'Phone' },
      { k: 'contractAmount', label: 'Contract amount (₹)', type: 'number' },
      { k: 'contractStart', label: 'Contract start', type: 'date' },
      { k: 'contractEnd', label: 'Contract end', type: 'date' },
      { k: 'description', label: 'Description', type: 'textarea', full: true },
      { k: 'isActive', label: 'Active', type: 'checkbox' },
    ],
  },

};

/* --------------------------- form helpers --------------------------- */

function resolveOptions(field) {
  const source = field.options;
  if (!source) return [];
  const list = typeof source === 'function' ? source(state) : Array.isArray(source) ? source : (state.options?.[source] ?? []);
  return list.map((item) => (typeof item === 'string' ? { value: item, label: item } : item));
}

function fieldHtml(field, value) {
  const id = `f_${field.k}`;
  const type = field.type ?? 'text';
  const err = `<p class="err" data-err="${field.k}"></p>`;
  const hint = field.hint ? `<div class="form-text">${esc(field.hint)}</div>` : '';

  if (type === 'checkbox') {
    return `
      <div class="field ${field.full ? 'full' : ''}">
        <div class="form-check">
          <input class="form-check-input" id="${id}" name="${field.k}" type="checkbox" ${value ? 'checked' : ''} />
          <label class="form-check-label" for="${id}">${esc(field.label)}</label>
        </div>
        ${err}
      </div>`;
  }

  let control;
  if (type === 'select') {
    const options = resolveOptions(field);
    control = `
      <select class="form-select" id="${id}" name="${field.k}">
        ${field.placeholder ? `<option value="">${esc(field.placeholder)}</option>` : ''}
        ${options.map((option) => `<option value="${esc(option.value)}" ${String(option.value) === String(value ?? '') ? 'selected' : ''}>${esc(option.label)}</option>`).join('')}
      </select>`;
  } else if (type === 'textarea') {
    control = `<textarea class="form-control" id="${id}" name="${field.k}" placeholder="${esc(field.placeholder ?? '')}">${esc(value ?? '')}</textarea>`;
  } else {
    control = `<input class="form-control" id="${id}" name="${field.k}" type="${type}" value="${esc(value ?? '')}" placeholder="${esc(field.placeholder ?? '')}" />`;
  }

  return `
    <div class="field ${field.full ? 'full' : ''}">
      <label class="form-label" for="${id}">${esc(field.label)}${field.required ? ' *' : ''}</label>
      ${control}
      ${hint}
      ${err}
    </div>`;
}

function readForm(form, fields) {
  const body = {};
  for (const field of fields) {
    const input = form.elements[field.k];
    if (!input) continue;
    if (field.type === 'checkbox') body[field.k] = input.checked;
    else if (field.type === 'number') body[field.k] = input.value === '' ? null : Number(input.value);
    else body[field.k] = input.value;
  }
  return body;
}

function closeModal() {
  document.getElementById('modal-root').innerHTML = '';
}

function openForm(key, row = null) {
  const resource = RESOURCES[key];
  const title = row ? `Edit ${resource.title.toLowerCase()}` : resource.newLabel;

  const fields = resource.fields
    .map((field) => {
      // A new form needs safe defaults. A login is created as a flat member
      // unless the admin picks another role, so nobody gets an admin login
      // by accident.
      const fallback = field.defaultValue ?? (field.k === 'status' ? 'Active' : '');
      return fieldHtml(field, row ? row[field.k] : fallback);
    })
    .join('');

  document.getElementById('modal-root').innerHTML = `
    <div class="modal-back">
      <div class="modal-box" role="dialog" aria-modal="true">
        <h2>${esc(title)}</h2>
        <p class="modal-sub">${esc(resource.sub ?? '')}</p>
        <div class="alert alert-danger py-2" id="modal-error" hidden></div>
        <form id="modal-form">
          <div class="form-grid">${fields}</div>
          <div class="modal-foot">
            <button type="button" class="btn btn-outline-secondary" id="cancel">Cancel</button>
            <button type="submit" class="btn btn-primary" id="save">Save</button>
          </div>
        </form>
      </div>
    </div>`;

  document.getElementById('cancel').onclick = closeModal;
  document.querySelector('.modal-back').addEventListener('click', (event) => {
    if (event.target.classList.contains('modal-back')) closeModal();
  });

  const form = document.getElementById('modal-form');
  const errorBox = document.getElementById('modal-error');
  const save = document.getElementById('save');

  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    errorBox.hidden = true;
    form.querySelectorAll('[data-err]').forEach((node) => { node.textContent = ''; });
    save.disabled = true;
    save.textContent = 'Saving…';

    try {
      const body = readForm(form, resource.fields);
      if (row) await api(resource.update(row.id), { method: 'PUT', body });
      else await api(resource.create, { method: 'POST', body });

      closeModal();
      toast(row ? 'Saved' : 'Added');
      render();
    } catch (error) {
      const fieldsErrors = error.details?.fields ?? {};
      let shown = false;
      for (const [field, message] of Object.entries(fieldsErrors)) {
        const node = form.querySelector(`[data-err="${field}"]`);
        if (node) {
          node.textContent = message;
          shown = true;
        }
      }
      if (!shown) {
        errorBox.textContent = error.message;
        errorBox.hidden = false;
      }
    } finally {
      save.disabled = false;
      save.textContent = 'Save';
    }
  });
}

/* --------------------------- table helpers --------------------------- */

function cellHtml(column, row) {
  let value = column.value ? column.value(row) : row[column.k];
  if (column.moneyFlat) {
    return `<td>${value ? money(value) : '—'}</td>`;
  }
  if (value === null || value === undefined || value === '') value = column.empty ?? '—';
  if (column.money) value = money(value);
  if (column.badge) {
    return `<td><span class="${badgeClass(value)}">${esc(value)}</span></td>`;
  }
  if (column.strong) return `<td><strong>${esc(value)}</strong></td>`;
  return `<td>${esc(value)}</td>`;
}

function rowHtml(resource, row) {
  const cells = resource.columns.map((column) => cellHtml(column, row)).join('');
  const approve = resource.approve && row.status === 'Pending'
    ? `<button class="btn btn-success btn-sm" data-approve="${esc(row.id)}">Approve</button> `
    : '';
  const reject = resource.reject && row.status === 'Pending'
    ? `<button class="btn btn-outline-danger btn-sm" data-reject="${esc(row.id)}">Reject</button> `
    : '';
  const toggle = resource.toggle && row.status !== 'Pending'
    ? `<button class="btn ${row.status === 'Blocked' ? 'btn-success' : 'btn-outline-warning'} btn-sm" data-toggle="${esc(row.id)}">${row.status === 'Blocked' ? 'Unblock' : 'Block'}</button> `
    : '';
  return `<tr>
    ${cells}
    <td class="text-end text-nowrap">
      ${approve}${reject}${toggle}
      <button class="btn btn-outline-secondary btn-sm" data-edit="${esc(row.id)}"><i class="bi bi-pencil"></i></button>
      <button class="btn btn-outline-danger btn-sm" data-del="${esc(row.id)}"><i class="bi bi-trash"></i></button>
    </td>
  </tr>`;
}

RESOURCES.users = {
  title: 'Users & Access',
  sub: 'Logins for tenants and staff',
  list: '/api/admin/users',
  rowsKey: 'users',
  create: '/api/admin/users',
  update: (id) => `/api/admin/users/${id}`,
  remove: (id) => `/api/admin/users/${id}`,
  toggle: (id) => `/api/admin/users/${id}/toggle`,
  approve: (id) => `/api/admin/users/${id}/approve`,
  reject: (id) => `/api/admin/users/${id}/reject`,
  newLabel: 'New Login',
  stats: (s, rows) => [
    ['Admins', rows.filter((r) => r.role === 'admin').length],
    ['Staff Logins', rows.filter((r) => r.role === 'caretaker').length],
    ['Owner Logins', rows.filter((r) => r.role === 'owner').length],
    ['Tenant Logins', rows.filter((r) => r.role === 'tenant').length],
    ['Pending Approval', rows.filter((r) => r.status === 'Pending').length],
    ['Blocked', rows.filter((r) => r.status === 'Blocked').length],
  ],
  columns: [
    { k: 'fullName', label: 'Name', strong: true },
    { k: 'email', label: 'Email' },
    { k: 'roleLabel', label: 'Role' },
    { k: 'workLabel', label: 'Flat / Work' },
    { k: 'phone', label: 'Phone' },
    { k: 'status', label: 'Status', badge: true },
  ],
  fields: [
    { k: 'fullName', label: 'Name', required: true },
    { k: 'email', label: 'Email', type: 'email', required: true },
    { k: 'role', label: 'Role', type: 'select', defaultValue: 'tenant', options: (s) => (s.options?.userRoles || []).map((r) => ({ value: r.value, label: r.label })) },
    { k: 'phone', label: 'Phone' },
    { k: 'password', label: 'Password', type: 'password', required: true, hint: 'Leave empty to keep the old password when editing.' },
    { k: 'flatNumber', label: 'Flat (tenant only)', type: 'select', options: (s) => (s.options?.flats || []).map((f) => ({ value: f.flatNumber, label: `Flat ${f.flatNumber} · ${f.flatType}` })), placeholder: 'No flat' },
    { k: 'staffRole', label: 'Staff role (staff only)', type: 'select', options: 'staffRoles', placeholder: 'Choose work' },
    { k: 'joinDate', label: 'Join date (staff / owner)', type: 'date' },
    { k: 'status', label: 'Status', type: 'select', options: 'peopleStatus' },
    { k: 'address', label: 'Address', full: true },
    { k: 'aadharNumber', label: 'Aadhaar number' },
    { k: 'checkInDate', label: 'Check-in date (tenant)', type: 'date' },
    { k: 'leaseEndDate', label: 'Lease end date (tenant)', type: 'date' },
    { k: 'notes', label: 'Notes', type: 'textarea', full: true },
  ],
};
RESOURCES.waterbills = {
  title: 'Bill Entry',
  sub: 'Municipal water bill',
  list: '/api/admin/water-bills', rowsKey: 'waterBills',
  create: '/api/admin/water-bills', update: (id) => `/api/admin/water-bills/${id}`, remove: (id) => `/api/admin/water-bills/${id}`,
  newLabel: 'Bill Entry',
  columns: [{ k: 'month', label: 'Month', strong: true }, { k: 'units', label: 'Units' }, { k: 'amount', label: 'Amount', money: true }, { k: 'status', label: 'Status', badge: true }],
  fields: [{ k: 'month', label: 'Month', type: 'month', required: true }, { k: 'units', label: 'Units', type: 'number' }, { k: 'amount', label: 'Amount (₹)', type: 'number' }, { k: 'dueDate', label: 'Due date', type: 'date' }, { k: 'status', label: 'Status', type: 'select', options: 'waterBillStatus' }],
};

function resourceView(key) {
  const resource = RESOURCES[key];

  return {
    async html() {
      let listUrl = resource.list;
      if (resource.listPeriod) {
        state.expensePeriod = state.expensePeriod || currentPeriod();
        listUrl = `${resource.list}?period=${state.expensePeriod}`;
      }
      const data = await api(listUrl);
      const rows = data[resource.rowsKey] ?? [];
      state.rows[key] = rows;
      state.data = data;
      const computed = resource.stats ? resource.stats(data.stats ?? data, rows) : null;
      const statsHtml = computed && computed.length
        ? `<div class="row g-3 mb-4">${computed.map(([label, value]) => statCard('bi-circle', 'blue', label, value)).join('')}</div>`
        : '';
      const periodHtml = resource.listPeriod
        ? `<div class="mb-3">${monthYearHtml('expenses', data.period || state.expensePeriod)}</div>`
        : '';

      return `
        <div class="page-header">
          <div>
            <h2>${esc(resource.title)}</h2>
            <p class="text-muted mb-0">${esc(resource.sub ?? '')}</p>
          </div>
          <button class="btn btn-primary" id="new"><i class="bi bi-plus-lg"></i> ${esc(resource.newLabel)}</button>
        </div>
        ${periodHtml}${statsHtml}
        <div class="card">
          <div class="card-body">
            <div class="d-flex gap-2 align-items-center flex-wrap mb-3">
              <input class="form-control" id="search" placeholder="Search ${esc(resource.title.toLowerCase())}…" style="max-width:300px" />
              <span class="text-muted" id="count"></span>
            </div>
            <div class="table-responsive">
              <table class="table table-hover mb-0">
                <thead><tr>${resource.columns.map((column) => `<th>${esc(column.label)}</th>`).join('')}<th class="text-end">Actions</th></tr></thead>
                <tbody></tbody>
              </table>
            </div>
          </div>
        </div>`;
    },

    bind(root) {
      const resource2 = RESOURCES[key];
      const rows = state.rows[key] ?? [];
      const tbody = root.querySelector('tbody');
      const count = root.querySelector('#count');

      const draw = (query = '') => {
        const text = query.trim().toLowerCase();
        const shown = rows.filter((row) => !text || JSON.stringify(row).toLowerCase().includes(text));
        tbody.innerHTML = shown.length
          ? shown.map((row) => rowHtml(resource2, row)).join('')
          : `<tr><td colspan="${resource2.columns.length + 1}" class="text-muted">Nothing here yet.</td></tr>`;
        count.textContent = `${shown.length} of ${rows.length}`;
      };

      draw();
      root.querySelector('#search').oninput = (event) => draw(event.target.value);
      const viewBtn = root.querySelector('#expenses-view');
      if (viewBtn) viewBtn.onclick = () => { state.expensePeriod = readMonthYear('expenses', currentPeriod()); render(); };
      root.querySelector('#new').onclick = () => openForm(key);

      root.querySelector('tbody').addEventListener('click', async (event) => {
        const edit = event.target.closest('[data-edit]');
        const del = event.target.closest('[data-del]');
        const approve = event.target.closest('[data-approve]');
        const reject = event.target.closest('[data-reject]');
        const toggle = event.target.closest('[data-toggle]');

        if (toggle) {
          try {
            await api(resource2.toggle(toggle.dataset.toggle), { method: 'POST' });
            toast('Login status changed');
            render();
          } catch (error) { toast(error.message, true); }
        }

        if (edit) {
          const row = rows.find((item) => item.id === edit.dataset.edit);
          if (row) openForm(key, row);
        }

        if (del) {
          const row = rows.find((item) => item.id === del.dataset.del);
          if (!row) return;
          if (!confirm('Delete this record? This cannot be undone.')) return;
          try {
            await api(resource2.remove(row.id), { method: 'DELETE' });
            toast('Deleted');
            render();
          } catch (error) {
            toast(error.message, true);
          }
        }

        if (reject) {
          if (!confirm('Reject this new account request? The user cannot log in.')) return;
          try {
            await api(resource2.reject(reject.dataset.reject), { method: 'POST' });
            toast('Account request rejected');
            render();
          } catch (error) {
            toast(error.message, true);
          }
        }

        if (approve) {
          try {
            await api(resource2.approve(approve.dataset.approve), { method: 'POST' });
            toast('Member approved');
            render();
          } catch (error) {
            toast(error.message, true);
          }
        }
      });
    },
  };
}

/* ------------------------------ views ------------------------------ */

/* Coloured icon tile like the live dashboard stat cards. */
const statCard = (icon, colour, label, value, sub = '') => `
  <div class="col-12 col-sm-6 col-xl-3">
    <div class="card stat-card h-100">
      <div class="stat-icon ico-${colour}"><i class="bi ${icon}"></i></div>
      <div>
        <div class="stat-label">${esc(label)}</div>
        <div class="stat-value">${esc(value)}</div>
        ${sub ? `<div class="stat-sub">${esc(sub)}</div>` : ''}
      </div>
    </div>
  </div>`;

const dashboard = {
  async html() {
    const data = await api('/api/admin/summary');
    const rentLabel = `Rent Collected (${esc(data.periodLabel)})`;
    const pendingRows = (data.pendingRequests || []).map((row) => `<tr><td><strong>${esc(row.fullName ?? row.name ?? '—')}</strong></td><td>${esc(row.email ?? '—')}</td><td>${row.flatNumber ? `Flat ${esc(row.flatNumber)}` : '—'}</td><td><span class="${badgeClass(row.status)}">${esc(row.status ?? 'Pending')}</span></td><td class="text-end text-nowrap"><button class="btn btn-success btn-sm" data-pending-approve="${esc(row.id)}">Approve</button> <button class="btn btn-outline-danger btn-sm" data-pending-reject="${esc(row.id)}">Reject</button></td></tr>`).join('');
    const rows = (data.rentStatus || []).map((row) => `<tr><td><strong>${esc(row.flatNumber)}</strong></td><td>${esc(row.tenantName ?? '—')}</td><td>${money(row.amount)}</td><td><span class="${badgeClass(row.status)}">${esc(row.status)}</span></td></tr>`).join('');
    return `
      <div class="page-header"><div><h2>Dashboard — Welcome!</h2><p class="text-muted mb-0">Today's info at a glance</p></div></div>
      <div class="row g-3 mb-4">
        ${statCard('bi-building', 'blue', 'Total Flats', data.flats.total, `${data.flats.occupied} occupied · ${data.flats.vacant} vacant`)}
        ${statCard('bi-cash-stack', 'green', rentLabel, money(data.rent.collected), `${data.rent.paidCount} of ${data.rent.total} flats paid`)}
        ${statCard('bi-hourglass-split', 'amber', 'Overdue Rent', money(data.overdueRent?.amount ?? 0), `${data.overdueRent?.count ?? 0} flats overdue`)}
        ${statCard('bi-person-badge', 'blue', 'Staff', data.people.staff, 'full-time & part-time')}
        ${statCard('bi-droplet-half', 'blue', 'Water Expense', money(data.waterExpense ?? 0), `${data.tankersThisMonth.count} tankers this month`)}
        ${statCard('bi-tools', 'red', 'Complaints', data.complaints.total, `${data.complaints.open} open · ${data.complaints.inProgress} in progress`)}
        ${statCard('bi-shield-lock', 'green', 'Total Deposit', money(data.totalDeposit ?? 0), `${data.depositTenantCount ?? 0} tenants`)}
        ${statCard('bi-graph-up-arrow', 'green', 'Net Income', money(data.netIncome ?? 0), 'after all expenses')}
      </div>
      ${pendingRows ? `<div class="card mb-4"><div class="card-body"><div class="d-flex justify-content-between align-items-center mb-3"><h5 class="card-title mb-0">New account requests</h5><span class="text-muted">Waiting for approval</span></div><div class="table-responsive"><table class="table table-hover mb-0"><thead><tr><th>Name</th><th>Email</th><th>Flat</th><th>Status</th><th class="text-end">Actions</th></tr></thead><tbody>${pendingRows}</tbody></table></div></div></div>` : ''}
      <div class="card">
        <div class="card-body">
          <div class="d-flex justify-content-between align-items-center mb-3">
            <h5 class="card-title mb-0">${esc(data.periodLabel)} — Rent Status</h5>
            <span class="text-muted">This month's rent</span>
          </div>
          <div class="table-responsive"><table class="table table-hover mb-0">
            <thead><tr><th>Flat</th><th>Tenant</th><th>Rent</th><th>Status</th></tr></thead>
            <tbody>${rows || '<tr><td colspan="4" class="text-muted">No flats.</td></tr>'}</tbody>
          </table></div>
        </div>
      </div>`;
  },
  bind(root) {
    root.querySelectorAll('[data-pending-approve]').forEach((button) => {
      button.onclick = async () => {
        try {
          await api(`/api/admin/users/${button.dataset.pendingApprove}/approve`, { method: 'POST' });
          toast('New account approved. The user can log in now.');
          render();
        } catch (error) { toast(error.message, true); }
      };
    });
    root.querySelectorAll('[data-pending-reject]').forEach((button) => {
      button.onclick = async () => {
        if (!confirm('Reject this new account request?')) return;
        try {
          await api(`/api/admin/users/${button.dataset.pendingReject}/reject`, { method: 'POST' });
          toast('Account request rejected');
          render();
        } catch (error) { toast(error.message, true); }
      };
    });
  },
};

/* Set the rent due date of each flat. */
const dueDates = {
  async html() {
    const data = await api('/api/admin/flats');
    const rows = data.flats ?? [];
    const body = rows.length
      ? rows.map((row) => `<tr>
          <td><strong>Flat ${esc(row.flatNumber)}</strong></td>
          <td>${esc(row.tenantName ?? 'Vacant')}</td>
          <td><input type="date" class="form-control" style="max-width:190px" data-flat="${esc(row.flatNumber)}" value="${esc(row.dueDate ?? '')}" /></td>
        </tr>`).join('')
      : '<tr><td colspan="3" class="text-muted">No flats yet.</td></tr>';

    return `
      <div class="page-header">
        <div>
          <h2>Rent Due Dates</h2>
          <p class="text-muted mb-0">Set the rent due date of each flat</p>
        </div>
        <button class="btn btn-primary" id="save-due-dates"><i class="bi bi-check-lg"></i> Save due dates</button>
      </div>
      <div class="card">
        <div class="card-body">
          <p class="text-muted">The day of each date is used for every month. Empty means no due date in the app.</p>
          <div class="table-responsive"><table class="table table-hover mb-0">
            <thead><tr><th>Flat</th><th>Tenant</th><th>Rent due date</th></tr></thead>
            <tbody>${body}</tbody>
          </table></div>
        </div>
      </div>`;
  },
  bind(root) {
    root.querySelector('#save-due-dates').onclick = async (event) => {
      const button = event.currentTarget;
      const dueDates = [...root.querySelectorAll('[data-flat]')].map((input) => ({
        flatNumber: input.dataset.flat,
        dueDate: input.value || null,
      }));
      button.disabled = true;
      try {
        await api('/api/admin/rent-due-dates', { method: 'PUT', body: { dueDates } });
        toast('Due dates saved');
        render();
      } catch (error) {
        toast(error.message, true);
      } finally {
        button.disabled = false;
      }
    };
  },
};

const rent = {
  async html() {
    const period = state.rentPeriod || currentPeriod();
    const data = await api(`/api/admin/rent?period=${period}`);
    const leavingData = await api('/api/admin/leaving').catch(() => ({ leaving: [] }));
    state.rows.leaving = leavingData.leaving || [];
    state.rentPeriod = data.period;
    state.rows.rent = data.payments;

    const methods = data.methods ?? ['Cash', 'Card', 'UPI'];
    const rows = data.payments.length
      ? data.payments.map((row) => {
          const awaiting = Boolean(row.submittedAt) && row.status !== 'Paid';
          const chosenMethod = row.method ?? 'Cash';
          const methodOptions = methods
            .map((method) => `<option value="${esc(method)}"${method === chosenMethod ? ' selected' : ''}>${esc(method)}</option>`)
            .join('');
          const methodCell = row.status === 'Paid'
            ? esc(row.method ?? '—')
            : `<select class="form-select form-select-sm" data-method-for="${esc(row.id)}" style="min-width:110px">${methodOptions}</select>`;
          const screenshotCell = row.screenshotUrl
            ? `<a href="${esc(row.screenshotUrl)}" target="_blank" rel="noopener" class="d-inline-flex align-items-center gap-2 text-decoration-none">
                 <img src="${esc(row.screenshotUrl)}" alt="Payment screenshot" style="width:56px;height:56px;object-fit:cover;border-radius:6px;border:1px solid #dee2e6" />
                 <span>View</span>
               </a>`
            : '—';
          const qrAssigned = String(row.paymentQrSlot ?? '');
          const qrCell = `<select class="form-select form-select-sm" data-qr-for="${esc(row.flatNumber)}" style="min-width:110px">
              <option value=""${qrAssigned === '' ? ' selected' : ''}>Auto (half-half)</option>
              <option value="1"${qrAssigned === '1' ? ' selected' : ''}>QR 1</option>
              <option value="2"${qrAssigned === '2' ? ' selected' : ''}>QR 2</option>
            </select>
            <div class="text-muted small">Now: ${esc(row.paymentQrLabel ?? '')}${qrAssigned ? '' : ' (Auto)'}</div>`;
          const action = row.status === 'Paid'
            ? `<button class="btn btn-outline-secondary btn-sm" data-unpay="${esc(row.id)}">Undo</button>`
            : awaiting
              ? `<button class="btn btn-success btn-sm" data-approve="${esc(row.id)}">Approve</button>`
              : `<button class="btn btn-success btn-sm" data-pay="${esc(row.id)}">Collect</button>`;
          return `<tr>
          <td><strong>${esc(row.flatNumber)}</strong></td>
          <td>${esc(row.tenantName ?? '—')}</td>
          <td>${money(row.amount)}</td>
          <td><span class="${badgeClass(row.status)}">${esc(row.status)}</span>${awaiting ? '<br /><span class="badge bg-warning text-dark">Awaiting approval</span>' : ''}</td>
          <td>${methodCell}</td>
          <td>${esc(row.dueDate ?? 'No due date')}</td>
          <td>${esc(row.paidDate ?? '—')}</td>
          <td>${esc(row.receiptNo ?? '—')}</td>
          <td>${screenshotCell}</td>
          <td>${qrCell}</td>
          <td class="text-end text-nowrap">
            ${action}
            <button class="btn btn-outline-danger btn-sm" data-del="${esc(row.id)}"><i class="bi bi-trash"></i></button>
          </td>
        </tr>`;
        }).join('')
      : `<tr><td colspan="11" class="text-muted">No bills for this month. Use "Generate bills". Next month's bill is created automatically when a payment is collected.</td></tr>`;

    return `
      <div class="page-header">
        <div>
          <h2>Rent Collection</h2>
          <p class="text-muted mb-0">Collect monthly rent and view dues</p>
        </div>
        <div class="d-flex gap-2 align-items-center">
          <input type="month" class="form-control" id="period" value="${esc(data.period)}" />
          <button class="btn btn-primary" id="generate"><i class="bi bi-plus-lg"></i> Generate bills</button>
        </div>
      </div>

      <div class="row g-3 mb-4">
        ${statCard('bi-receipt', 'blue', `Collected (${data.totals.paidCount ?? 0} of ${data.totals.total ?? 0} flats paid)`, money(data.totals.collected ?? 0))}
        ${statCard('bi-hourglass-split', 'amber', 'Overdue', money(data.overdue?.amount ?? 0), `${data.overdue?.count ?? 0} flats overdue`)}
        ${statCard('bi-cash-stack', 'green', 'Collected', money(data.totals.collected ?? 0))}
        ${statCard('bi-hourglass-split', 'amber', 'Pending', money(data.totals.pending ?? 0))}
      </div>

      <div class="card mb-4">
        <div class="card-body">
          <h5 class="card-title mb-3">Payment QR (UPI) — 2 QRs</h5>
          <p class="text-muted">Upload both QRs. You decide per flat (table below, or Flats form) which QR its member sees. With no choice, the active flats split automatically: first half QR 1, second half QR 2.</p>
          <div class="row g-3">
            ${[1, 2].map((slot) => {
              const url = slot === 1 ? data.paymentQrUrl : data.paymentQr2Url;
              return `<div class="col-md-6">
                <div class="border rounded p-3 h-100">
                  <h6 class="mb-2">QR ${slot}</h6>
                  <div class="d-flex gap-3 align-items-start flex-wrap">
                    ${url ? `<img src="${esc(url)}" alt="Payment QR ${slot}" style="width:140px;height:140px;object-fit:contain;border:1px solid #dee2e6;border-radius:8px" />` : '<p class="text-muted mb-0">No QR uploaded yet.</p>'}
                    <div>
                      <input type="file" class="form-control" id="qr${slot}-file" accept="image/png,image/jpeg,image/webp" />
                      <button class="btn btn-primary mt-2" id="qr${slot}-upload" type="button">Upload QR ${slot}</button>
                      <p class="text-muted small mt-2 mb-0" id="qr${slot}-status"></p>
                    </div>
                  </div>
                </div>
              </div>`;
            }).join('')}
          </div>
          <div class="d-flex gap-2 mt-3 flex-wrap">
            <button class="btn btn-outline-primary btn-sm" id="qr-half" type="button">Split half-half now (QR 1 / QR 2)</button>
            <button class="btn btn-outline-secondary btn-sm" id="qr-auto" type="button">Back to Auto for all flats</button>
          </div>
        </div>
      </div>

      <div class="card mb-4">
        <div class="card-body">
          <h5 class="card-title mb-3">Leaving flat requests</h5>
          <p class="text-muted">Requests from the tenant app.</p>
          <div class="table-responsive"><table class="table table-hover mb-0">
            <thead><tr><th>Flat</th><th>Tenant</th><th>Leaving date</th><th>Reason</th><th>Phone</th><th>Status</th><th class="text-end">Action</th></tr></thead>
            <tbody id="leaving-rows">${(leavingData.leaving || []).length ? (leavingData.leaving || []).map((row) => `<tr><td><strong>${esc(row.flatNumber)}</strong></td><td>${esc(row.tenantName ?? '—')}</td><td>${esc(row.leavingDate)}</td><td>${esc(row.reason ?? '—')}</td><td>${esc(row.phone ?? '—')}</td><td><span class="${badgeClass(row.status)}">${esc(row.status)}</span></td><td class="text-end text-nowrap">${row.status === 'Pending' ? `<button class="btn btn-success btn-sm" data-leave-approve="${esc(row.id)}">Approve</button> <button class="btn btn-outline-danger btn-sm" data-leave-reject="${esc(row.id)}">Reject</button>` : ''}</td></tr>`).join('') : '<tr><td colspan="7" class="text-muted">No leaving requests.</td></tr>'}</tbody>
          </table></div>
        </div>
      </div>

      <div class="card">
        <div class="card-body">
          <div class="d-flex justify-content-between align-items-center mb-3">
            <h5 class="card-title mb-0">Payments</h5>
            <span class="text-muted">${esc(data.period)}</span>
          </div>
          <div class="table-responsive"><table class="table table-hover mb-0">
            <thead><tr><th>Flat</th><th>Tenant</th><th>Rent</th><th>Status</th><th>Payment Method</th><th>Due Date</th><th>Paid Date</th><th>Receipt</th><th>Screenshot</th><th>Member QR</th><th class="text-end">Action</th></tr></thead>
            <tbody id="payments-rows">${rows}</tbody>
          </table></div>
        </div>
      </div>`;
  },

  bind(root) {
    root.querySelector('#period').onchange = (event) => {
      state.rentPeriod = event.target.value;
      render();
    };

    for (const slot of [1, 2]) {
      const qrUpload = root.querySelector(`#qr${slot}-upload`);
      if (qrUpload) qrUpload.onclick = async () => {
        const fileInput = root.querySelector(`#qr${slot}-file`);
        const status = root.querySelector(`#qr${slot}-status`);
        const file = fileInput?.files?.[0];
        if (!file) { status.textContent = 'Choose a QR image first.'; return; }
        try {
          const token = localStorage.getItem(TOKEN_KEY);
          const response = await fetch(`/api/admin/payment-qr?slot=${slot}`, { method: 'POST', headers: { authorization: `Bearer ${token}`, 'content-type': file.type || 'image/png' }, body: file });
          const data = await response.json().catch(() => ({}));
          if (!response.ok) throw new Error(data.error || 'Upload failed');
          toast(`QR ${slot} uploaded`);
          render();
        } catch (error) { status.textContent = error.message; toast(error.message, true); }
      };
    }

    const setQrMode = async (mode, message) => {
      try {
        await api('/api/admin/payment-qr-assignments', { method: 'PUT', body: { mode } });
        toast(message);
        render();
      } catch (error) { toast(error.message, true); }
    };
    const qrHalf = root.querySelector('#qr-half');
    if (qrHalf) qrHalf.onclick = () => setQrMode('half', 'Flats split half-half: first half QR 1, rest QR 2');
    const qrAuto = root.querySelector('#qr-auto');
    if (qrAuto) qrAuto.onclick = () => setQrMode('auto', 'All flats back to Auto (half-half)');

    root.querySelector('#payments-rows')?.addEventListener('change', async (event) => {
      const select = event.target.closest('[data-qr-for]');
      if (!select) return;
      try {
        await api('/api/admin/payment-qr-assignments', {
          method: 'PUT',
          body: { flatNumber: select.dataset.qrFor, paymentQrSlot: select.value },
        });
        toast(select.value ? `Flat ${select.dataset.qrFor} will see QR ${select.value}` : `Flat ${select.dataset.qrFor} back to Auto`);
        render();
      } catch (error) { toast(error.message, true); }
    });

    root.querySelector('#generate').onclick = async () => {
      try {
        const result = await api('/api/admin/rent/generate', {
          method: 'POST',
          body: { period: state.rentPeriod || currentPeriod() },
        });
        toast(`${result.created} bill(s) created for ${result.periodLabel}`);
        render();
      } catch (error) {
        toast(error.message, true);
      }
    };

    root.querySelector('#leaving-rows')?.addEventListener('click', async (event) => {
      const approve = event.target.closest('[data-leave-approve]');
      const reject = event.target.closest('[data-leave-reject]');
      if (!approve && !reject) return;
      const id = approve ? approve.dataset.leaveApprove : reject.dataset.leaveReject;
      try {
        await api(`/api/admin/leaving/${id}`, { method: 'PUT', body: { status: approve ? 'Approved' : 'Rejected' } });
        toast(approve ? 'Leaving request approved' : 'Leaving request rejected');
        render();
      } catch (error) { toast(error.message, true); }
    });

    root.querySelector('#payments-rows').addEventListener('click', async (event) => {
      const pay = event.target.closest('[data-pay]');
      const approve = event.target.closest('[data-approve]');
      const unpay = event.target.closest('[data-unpay]');
      const del = event.target.closest('[data-del]');
      const id = pay ? pay.dataset.pay : approve ? approve.dataset.approve : null;
      const methodOf = (rentId) =>
        root.querySelector(`[data-method-for="${rentId}"]`)?.value || 'Cash';

      try {
        if (pay) {
          const result = await api(`/api/admin/rent/${id}`, {
            method: 'PUT',
            body: { status: 'Paid', method: methodOf(id) },
          });
          toast(result.nextBill?.dueDate
            ? `Rent marked paid. Next month due ${result.nextBill.dueDate}.`
            : 'Rent marked paid');
          render();
        }
        if (approve) {
          // The member uploaded the payment screenshot. The admin checks
          // it and approves the chosen method.
          const result = await api(`/api/admin/rent/${id}`, {
            method: 'PUT',
            body: { status: 'Paid', method: methodOf(id) },
          });
          toast(result.nextBill?.dueDate
            ? `Payment approved. Rent collected. Next month due ${result.nextBill.dueDate}.`
            : 'Payment approved. Rent collected.');
          render();
        }
        if (unpay) {
          await api(`/api/admin/rent/${unpay.dataset.unpay}`, { method: 'PUT', body: { status: 'Pending' } });
          toast('Changed to pending');
          render();
        }
        if (del) {
          if (!confirm('Delete this rent record?')) return;
          await api(`/api/admin/rent/${del.dataset.del}`, { method: 'DELETE' });
          toast('Deleted');
          render();
        }
      } catch (error) {
        toast(error.message, true);
      }
    });
  },
};

/* Screenshots flat members uploaded. The admin checks each one here
   and approves (or rejects) the transaction. */
const paymentApprovals = {
  async html() {
    const period = state.approvalPeriod || '';
    const query = period ? `?period=${period}` : '';
    const data = await api(`/api/admin/rent/approvals${query}`);
    state.rows.approvals = data.payments;
    const methods = data.methods ?? ['Cash', 'Card', 'UPI'];

    const rows = data.payments.length
      ? data.payments.map((row) => {
          const chosenMethod = row.method ?? 'UPI';
          const methodOptions = methods
            .map((method) => `<option value="${esc(method)}"${method === chosenMethod ? ' selected' : ''}>${esc(method)}</option>`)
            .join('');
          return `<tr>
          <td>
            ${row.screenshotUrl
              ? `<a href="${esc(row.screenshotUrl)}" target="_blank" rel="noopener" title="Open screenshot">
                   <img src="${esc(row.screenshotUrl)}" alt="Payment screenshot" style="width:72px;height:72px;object-fit:cover;border-radius:8px;border:1px solid #dee2e6" />
                 </a>`
              : '—'}
          </td>
          <td><strong>${esc(row.flatNumber)}</strong></td>
          <td>${esc(row.tenantName ?? '—')}</td>
          <td>${esc(periodLabelText(row.period))}</td>
          <td>${money(row.amount)}</td>
          <td>${row.submittedAt ? esc(String(row.submittedAt).slice(0, 10)) : '—'}</td>
          <td><select class="form-select form-select-sm" data-approval-method="${esc(row.id)}" style="min-width:110px">${methodOptions}</select></td>
          <td class="text-end text-nowrap">
            <button class="btn btn-success btn-sm" data-approve-payment="${esc(row.id)}"><i class="bi bi-check-lg"></i> Approve</button>
            <button class="btn btn-outline-danger btn-sm" data-reject-payment="${esc(row.id)}">Reject</button>
          </td>
        </tr>`;
        }).join('')
      : '<tr><td colspan="8" class="text-muted">No payments waiting for approval. Screenshots flat members upload will appear here.</td></tr>';

    return `
      <div class="page-header">
        <div>
          <h2>Payment Approvals</h2>
          <p class="text-muted mb-0">Screenshots uploaded by flat members. Check the screenshot, then approve the transaction.</p>
        </div>
        <div class="d-flex gap-2 align-items-center">
          <input type="month" class="form-control" id="approval-period" value="${esc(period)}" />
          <button class="btn btn-outline-secondary" id="approval-all-periods" type="button">All periods</button>
        </div>
      </div>

      <div class="row g-3 mb-4">
        ${statCard('bi-hourglass-split', 'amber', 'Waiting for approval', `${data.count ?? 0} payment(s)`)}
        ${statCard('bi-cash-stack', 'green', 'Amount waiting', money(data.totalAmount ?? 0))}
      </div>

      <div class="card">
        <div class="card-body">
          <div class="table-responsive"><table class="table table-hover mb-0">
            <thead><tr><th>Screenshot</th><th>Flat</th><th>Tenant</th><th>Month</th><th>Amount</th><th>Submitted on</th><th>Method</th><th class="text-end">Action</th></tr></thead>
            <tbody id="approvals-rows">${rows}</tbody>
          </table></div>
        </div>
      </div>`;
  },

  bind(root) {
    root.querySelector('#approval-period').onchange = (event) => {
      state.approvalPeriod = event.target.value;
      render();
    };
    root.querySelector('#approval-all-periods').onclick = () => {
      state.approvalPeriod = '';
      render();
    };

    root.querySelector('#approvals-rows').addEventListener('click', async (event) => {
      const approve = event.target.closest('[data-approve-payment]');
      const reject = event.target.closest('[data-reject-payment]');
      if (!approve && !reject) return;
      const id = approve ? approve.dataset.approvePayment : reject.dataset.rejectPayment;

      try {
        if (approve) {
          const method = root.querySelector(`[data-approval-method="${id}"]`)?.value || 'UPI';
          const result = await api(`/api/admin/rent/${id}`, {
            method: 'PUT',
            body: { status: 'Paid', method },
          });
          toast(result.nextBill?.dueDate
            ? `Payment approved. Rent collected. Next month due ${result.nextBill.dueDate}.`
            : 'Payment approved. Rent collected.');
        } else {
          // Back to Pending and the submission is cleared, so the
          // member can upload a fresh screenshot.
          await api(`/api/admin/rent/${id}`, { method: 'PUT', body: { status: 'Pending' } });
          toast('Payment rejected. The member can upload again.');
        }
        render();
      } catch (error) {
        toast(error.message, true);
      }
    });
  },
};

/* Light bill (electricity bill) photos uploaded by staff. The admin
   and the owner approve them here, same as the mobile owner panel. */
const lightBills = {
  async html() {
    const data = await api('/api/admin/light-bills');
    const rows = data.lightBills || [];
    const approved = rows.filter((row) => row.status === 'Approved').length;

    const body = rows.length
      ? rows.map((row) => `<tr>
          <td>
            ${row.imageUrl
              ? `<a href="${esc(row.imageUrl)}" target="_blank" rel="noopener" title="Open photo">
                   <img src="${esc(row.imageUrl)}" alt="Light bill photo" style="width:64px;height:64px;object-fit:cover;border-radius:8px;border:1px solid #dee2e6" />
                 </a>`
              : '—'}
          </td>
          <td>${esc(row.staffName ?? '—')}</td>
          <td>${esc(String(row.createdAt ?? '').slice(0, 10))}</td>
          <td>${esc(row.note ?? '—')}</td>
          <td><span class="${badgeClass(row.status)}">${esc(row.status)}</span></td>
          <td class="text-end text-nowrap">
            ${row.status === 'Pending'
              ? `<button class="btn btn-success btn-sm" data-lb-approve="${esc(row.id)}"><i class="bi bi-check-lg"></i> Approve</button>
                 <button class="btn btn-outline-danger btn-sm" data-lb-reject="${esc(row.id)}">Reject</button>`
              : `<button class="btn btn-outline-secondary btn-sm" data-lb-undo="${esc(row.id)}">Undo</button>
                 <button class="btn btn-outline-danger btn-sm" data-lb-del="${esc(row.id)}"><i class="bi bi-trash"></i></button>`}
          </td>
        </tr>`).join('')
      : '<tr><td colspan="6" class="text-muted">No light bill photos uploaded by staff yet.</td></tr>';

    return `
      <div class="page-header">
        <div>
          <h2>Light Bills</h2>
          <p class="text-muted mb-0">Electricity bill photos uploaded by staff. Check the photo, then approve.</p>
        </div>
      </div>

      <div class="row g-3 mb-4">
        ${statCard('bi-hourglass-split', 'amber', 'Waiting for approval', `${data.pending ?? 0} upload(s)`)}
        ${statCard('bi-check-circle', 'green', 'Approved', `${approved} upload(s)`)}
      </div>

      <div class="card">
        <div class="card-body">
          <div class="table-responsive"><table class="table table-hover mb-0">
            <thead><tr><th>Photo</th><th>Uploaded by</th><th>Date</th><th>Note</th><th>Status</th><th class="text-end">Action</th></tr></thead>
            <tbody id="lightbills-rows">${body}</tbody>
          </table></div>
        </div>
      </div>`;
  },

  bind(root) {
    root.querySelector('#lightbills-rows').addEventListener('click', async (event) => {
      const approve = event.target.closest('[data-lb-approve]');
      const undo = event.target.closest('[data-lb-undo]');
      const reject = event.target.closest('[data-lb-reject]');
      const del = event.target.closest('[data-lb-del]');
      if (!approve && !undo && !reject && !del) return;

      try {
        if (approve) {
          await api(`/api/admin/light-bills/${approve.dataset.lbApprove}`, {
            method: 'PUT',
            body: { status: 'Approved' },
          });
          toast('Light bill approved');
          render();
        }
        if (undo) {
          await api(`/api/admin/light-bills/${undo.dataset.lbUndo}`, {
            method: 'PUT',
            body: { status: 'Pending' },
          });
          toast('Changed back to waiting');
          render();
        }
        if (reject) {
          if (!confirm('Reject and delete this light bill photo?')) return;
          await api(`/api/admin/light-bills/${reject.dataset.lbReject}`, { method: 'DELETE' });
          toast('Light bill rejected');
          render();
        }
        if (del) {
          if (!confirm('Delete this light bill photo?')) return;
          await api(`/api/admin/light-bills/${del.dataset.lbDel}`, { method: 'DELETE' });
          toast('Deleted');
          render();
        }
      } catch (error) {
        toast(error.message, true);
      }
    });
  },
};

/* Vacant flats: only admin/owner see this module. Notify sends the
   flat to staff and flat members as a notification. */
const vacantFlats = {
  async html() {
    const data = await api('/api/admin/flats');
    const rows = (data.flats || []).filter((row) => row.status === 'Vacant');
    const potential = rows.reduce((sum, row) => sum + (row.monthlyRent || 0), 0);

    const body = rows.length
      ? rows.map((row) => `<tr>
          <td><strong>${esc(row.flatNumber)}</strong></td>
          <td>${esc(row.flatType ?? '—')}</td>
          <td>${money(row.monthlyRent || 0)}</td>
          <td>${money(row.securityDeposit || 0)}</td>
          <td>${esc(row.dueDate ?? '—')}</td>
          <td class="text-end text-nowrap">
            <button class="btn btn-success btn-sm" data-vacant-notify="${esc(row.id)}"><i class="bi bi-bell"></i> Notify staff &amp; members</button>
          </td>
        </tr>`).join('')
      : '<tr><td colspan="6" class="text-muted">No vacant flats right now.</td></tr>';

    return `
      <div class="page-header">
        <div>
          <h2>Vacant Flats</h2>
          <p class="text-muted mb-0">Flats available for rent. Only admin and owner can see this.</p>
        </div>
      </div>

      <div class="row g-3 mb-4">
        ${statCard('bi-building', 'blue', 'Vacant flats', `${rows.length}`)}
        ${statCard('bi-cash-stack', 'green', 'Potential rent', money(potential))}
      </div>

      <div class="card">
        <div class="card-body">
          <div class="table-responsive"><table class="table table-hover mb-0">
            <thead><tr><th>Flat</th><th>Type</th><th>Rent</th><th>Deposit</th><th>Due date</th><th class="text-end">Action</th></tr></thead>
            <tbody id="vacant-rows">${body}</tbody>
          </table></div>
        </div>
      </div>`;
  },

  bind(root) {
    root.querySelector('#vacant-rows').addEventListener('click', async (event) => {
      const button = event.target.closest('[data-vacant-notify]');
      if (!button) return;
      button.disabled = true;
      try {
        await api(`/api/admin/flats/${button.dataset.vacantNotify}/notify-vacant`, { method: 'POST', body: {} });
        toast('Staff and flat members notified');
      } catch (error) {
        toast(error.message, true);
      } finally {
        button.disabled = false;
      }
    });
  },
};

const complaints = {
  async html() {
    const data = await api('/api/admin/complaints');
    state.rows.complaints = data.complaints;

    const rows = data.complaints.length
      ? data.complaints.map((row) => `<tr>
          <td><strong>Flat ${esc(row.flatNumber)}</strong><br /><span class="text-muted">${esc(row.tenantName ?? '')}</span></td>
          <td>${esc(row.category)}</td>
          <td><span class="${badgeClass(row.priority)}">${esc(row.priority)}</span></td>
          <td style="max-width:340px">${esc(row.description)}</td>
          <td>${esc(String(row.createdAt).slice(0, 10))}</td>
          <td>
            <select class="form-select form-select-sm" data-status="${esc(row.id)}">
              ${data.statuses.map((status) => `<option value="${esc(status)}" ${status === row.status ? 'selected' : ''}>${esc(status)}</option>`).join('')}
            </select>
          </td>
        </tr>`).join('')
      : `<tr><td colspan="6" class="text-muted">No complaints.</td></tr>`;

    return `
      <div class="page-header">
        <div>
          <h2>Complaints</h2>
          <p class="text-muted mb-0">Record &amp; manage residents' complaints</p>
        </div>
        <button class="btn btn-primary" id="new-complaint"><i class="bi bi-plus-lg"></i> Register Complaint</button>
      </div>
      <div id="complaint-form-wrap" class="card mb-4" style="display:none">
        <div class="card-body">
          <h5 class="card-title mb-3">Register Complaint</h5>
          <form id="complaint-form">
            <div class="form-grid">
              <div class="field"><label class="form-label" for="c-flat">Flat</label><select class="form-select" id="c-flat" name="flatNumber" required><option value="">Choose flat…</option>${(state.options?.flats ?? []).map((f) => `<option value="${esc(f.flatNumber)}">Flat ${esc(f.flatNumber)} — ${esc(f.tenantName ?? f.flatType)}</option>`).join('')}</select></div>
              <div class="field"><label class="form-label" for="c-cat">Category</label><select class="form-select" id="c-cat" name="category"><option>Water</option><option>Electricity</option><option>Plumbing</option><option>Cleaning</option><option>Lift</option><option>Security</option><option>Noise</option><option>Other</option></select></div>
              <div class="field"><label class="form-label" for="c-pri">Priority</label><select class="form-select" id="c-pri" name="priority"><option>Low</option><option selected>Medium</option><option>High</option><option>Urgent</option></select></div>
              <div class="field full"><label class="form-label" for="c-desc">Complaint</label><textarea class="form-control" id="c-desc" name="description" required></textarea></div>
            </div>
            <div class="modal-foot" style="justify-content:flex-start"><button class="btn btn-primary" type="submit">Register Complaint</button></div>
          </form>
        </div>
      </div>
      <div class="row g-3 mb-4">
        ${statCard('bi-list-ul', 'blue', 'Total', data.stats.total ?? 0)}
        ${statCard('bi-exclamation-circle', 'red', 'Open', data.stats.open ?? 0)}
        ${statCard('bi-gear', 'amber', 'In progress', data.stats.inProgress ?? 0)}
        ${statCard('bi-check-circle', 'green', 'Closed', data.stats.closed ?? 0)}
      </div>
      <div class="card">
        <div class="card-body">
          <h5 class="card-title mb-3">Complaint List</h5>
          <div class="table-responsive"><table class="table table-hover mb-0">
            <thead><tr><th>Flat</th><th>Category</th><th>Priority</th><th>Problem</th><th>Date</th><th>Status</th></tr></thead>
            <tbody>${rows}</tbody>
          </table></div>
        </div>
      </div>`;
  },

  bind(root) {
    const newBtn = root.querySelector('#new-complaint');
    const wrap = root.querySelector('#complaint-form-wrap');
    if (newBtn) newBtn.onclick = () => { wrap.style.display = wrap.style.display === 'none' ? '' : 'none'; };
    const form = root.querySelector('#complaint-form');
    if (form) form.addEventListener('submit', async (event) => {
      event.preventDefault();
      try {
        await api('/api/admin/complaints', { method: 'POST', body: {
          flatNumber: form.elements.flatNumber.value,
          category: form.elements.category.value,
          priority: form.elements.priority.value,
          description: form.elements.description.value,
        }});
        toast('Complaint registered');
        render();
      } catch (error) { toast(error.message, true); }
    });
    root.querySelectorAll('[data-status]').forEach((select) => {
      select.onchange = async () => {
        try {
          await api(`/api/admin/complaints/${select.dataset.status}`, {
            method: 'PUT',
            body: { status: select.value },
          });
          toast('Complaint updated');
        } catch (error) {
          toast(error.message, true);
        }
      };
    });
  },
};

const notices = {
  async html() {
    const data = await api('/api/admin/notices');

    const list = data.notices.length
      ? data.notices.map((row) => `<div class="card mb-3">
          <div class="card-body">
            <div class="d-flex justify-content-between align-items-start gap-3">
              <div>
                <strong>${esc(row.title)}</strong>
                ${row.isPinned ? `<span class="${badgeClass('Pending')}" style="margin-left:8px">Pinned</span>` : ''}
                <p class="text-muted small mb-0 mt-1">${esc(String(row.date).slice(0, 10))}</p>
              </div>
              <button class="btn btn-outline-danger btn-sm" data-del="${esc(row.id)}"><i class="bi bi-trash"></i></button>
            </div>
            <p class="mb-0 mt-2">${esc(row.content)}</p>
          </div>
        </div>`).join('')
      : '<p class="text-muted">No notices yet.</p>';

    return `
      <div class="page-header">
        <div>
          <h2>Notice Board</h2>
          <p class="text-muted mb-0">Society notices</p>
        </div>
      </div>
      <div class="card mb-4">
        <div class="card-body">
          <h5 class="card-title mb-3">Add Notice</h5>
          <form id="notice-form">
            <div class="form-grid">
              <div class="field full"><label class="form-label" for="n-title">Title</label><input class="form-control" id="n-title" name="title" placeholder="Water tanker on 14 Dec" /><p class="err" data-err="title"></p></div>
              <div class="field full"><label class="form-label" for="n-content">Text</label><textarea class="form-control" id="n-content" name="content"></textarea><p class="err" data-err="content"></p></div>
              <div class="field">
                <div class="form-check">
                  <input class="form-check-input" id="n-pin" name="isPinned" type="checkbox" />
                  <label class="form-check-label" for="n-pin">Pin on top</label>
                </div>
              </div>
            </div>
            <div class="modal-foot" style="justify-content:flex-start"><button class="btn btn-primary" type="submit">Post notice</button></div>
          </form>
        </div>
      </div>
      ${list}`;
  },

  bind(root) {
    const form = root.querySelector('#notice-form');

    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      form.querySelectorAll('[data-err]').forEach((node) => { node.textContent = ''; });

      try {
        await api('/api/admin/notices', {
          method: 'POST',
          body: {
            title: form.elements.title.value,
            content: form.elements.content.value,
            isPinned: form.elements.isPinned.checked,
          },
        });
        toast('Notice posted');
        render();
      } catch (error) {
        const fields = error.details?.fields ?? {};
        for (const [field, message] of Object.entries(fields)) {
          const node = form.querySelector(`[data-err="${field}"]`);
          if (node) node.textContent = message;
        }
        if (!Object.keys(fields).length) toast(error.message, true);
      }
    });

    root.querySelectorAll('[data-del]').forEach((button) => {
      button.onclick = async () => {
        if (!confirm('Delete this notice?')) return;
        try {
          await api(`/api/admin/notices/${button.dataset.del}`, { method: 'DELETE' });
          toast('Deleted');
          render();
        } catch (error) {
          toast(error.message, true);
        }
      };
    });
  },
};

const visitors = {
  async html() {
    const data = await api('/api/admin/visitors');
    const flatOptions = (state.options?.flats ?? [])
      .map((flat) => `<option value="${esc(flat.flatNumber)}">Flat ${esc(flat.flatNumber)}</option>`)
      .join('');

    const rows = data.visitors.length
      ? data.visitors.map((row) => `<tr>
          <td><strong>${esc(row.name)}</strong></td>
          <td>${esc(row.phone ?? '—')}</td>
          <td>${esc(row.vehicleNumber ?? '—')}</td>
          <td>${esc(row.flatNumber ?? '—')}</td>
          <td>${esc(row.purpose ?? '—')}</td>
          <td>${esc(String(row.checkIn).replace('T', ' ').slice(0, 16))}</td>
          <td>${row.checkOut ? esc(String(row.checkOut).replace('T', ' ').slice(0, 16)) : '—'}</td>
          <td>${row.checkOut ? `<span class="${badgeClass('Closed')}">Out</span>` : `<span class="${badgeClass('Active')}">Inside</span>`}</td>
          <td class="text-end text-nowrap">
            ${row.checkOut ? '' : `<button class="btn btn-outline-secondary btn-sm" data-out="${esc(row.id)}">Check out</button>`}
            <button class="btn btn-outline-danger btn-sm" data-del="${esc(row.id)}"><i class="bi bi-trash"></i></button>
          </td>
        </tr>`).join('')
      : `<tr><td colspan="9" class="text-muted">No visitors yet.</td></tr>`;

    return `
      <div class="page-header">
        <div>
          <h2>Visitor Log</h2>
          <p class="text-muted mb-0">Security gate entry/exit</p>
        </div>
      </div>
      <div class="row g-3 mb-4">
        ${statCard('bi-box-arrow-in-right', 'blue', 'Total Visitors', data.visitors.length)}
        ${statCard('bi-person-check', 'green', 'Inside', data.visitors.filter((v) => !v.checkOut).length)}
      </div>
      <div class="card mb-4">
        <div class="card-body">
          <h5 class="card-title mb-3">Visitor Entry</h5>
          <form id="visitor-form">
            <div class="form-grid">
              <div class="field"><label class="form-label" for="v-name">Name</label><input class="form-control" id="v-name" name="name" /><p class="err" data-err="name"></p></div>
              <div class="field"><label class="form-label" for="v-phone">Phone</label><input class="form-control" id="v-phone" name="phone" /></div>
              <div class="field"><label class="form-label" for="v-flat">Flat</label><select class="form-select" id="v-flat" name="flatNumber"><option value="">—</option>${flatOptions}</select></div>
              <div class="field"><label class="form-label" for="v-purpose">Purpose</label><input class="form-control" id="v-purpose" name="purpose" placeholder="Delivery, guest, repair…" /></div>
              <div class="field"><label class="form-label" for="v-vehicle">Vehicle number</label><input class="form-control" id="v-vehicle" name="vehicleNumber" /></div>
            </div>
            <div class="modal-foot" style="justify-content:flex-start"><button class="btn btn-primary" type="submit">Add entry</button></div>
          </form>
        </div>
      </div>
      <div class="card">
        <div class="card-body">
          <div class="table-responsive"><table class="table table-hover mb-0">
            <thead><tr><th>Visitor Name</th><th>Phone</th><th>Vehicle No.</th><th>Flat</th><th>Purpose</th><th>Check-in</th><th>Check-out</th><th>Status</th><th class="text-end">Action</th></tr></thead>
            <tbody>${rows}</tbody>
          </table></div>
        </div>
      </div>`;
  },

  bind(root) {
    const form = root.querySelector('#visitor-form');

    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      try {
        await api('/api/admin/visitors', {
          method: 'POST',
          body: {
            name: form.elements.name.value,
            phone: form.elements.phone.value,
            flatNumber: form.elements.flatNumber.value,
            purpose: form.elements.purpose.value,
            vehicleNumber: form.elements.vehicleNumber.value,
          },
        });
        toast('Visitor added');
        render();
      } catch (error) {
        toast(error.message, true);
      }
    });

    root.querySelector('tbody').addEventListener('click', async (event) => {
      const out = event.target.closest('[data-out]');
      const del = event.target.closest('[data-del]');
      try {
        if (out) {
          await api(`/api/admin/visitors/${out.dataset.out}/checkout`, { method: 'PUT' });
          toast('Checked out');
          render();
        }
        if (del) {
          if (!confirm('Delete this visitor entry?')) return;
          await api(`/api/admin/visitors/${del.dataset.del}`, { method: 'DELETE' });
          toast('Deleted');
          render();
        }
      } catch (error) {
        toast(error.message, true);
      }
    });
  },
};

const water = {
  async html() {
    const data = await api('/api/admin/water');
    state.rows.waterbills = data.bills.rows;
    const bills = data.bills.rows;
    const tankers = data.tankers.rows;
    const billRows = bills.length ? bills.map((row) => `<tr><td><strong>${esc(row.month)}</strong></td><td>${esc(row.units ?? '—')}</td><td>${money(row.amount)}</td><td><span class="${badgeClass(row.status)}">${esc(row.status || 'Pending')}</span></td><td class="text-end text-nowrap"><button class="btn btn-outline-secondary btn-sm" data-bill-edit="${esc(row.id)}"><i class="bi bi-pencil"></i></button> <button class="btn btn-outline-danger btn-sm" data-bill-del="${esc(row.id)}"><i class="bi bi-trash"></i></button></td></tr>`).join('')
      : `<tr><td colspan="5" class="text-muted">No water bills.</td></tr>`;
    const tankerRows = tankers.length ? tankers.map((row) => `<tr><td><strong>${esc(row.entryDate)}</strong></td><td>${esc(row.tankerSize)} L</td><td>${esc(row.supplierName ?? '—')} · ${esc(row.driverName ?? '—')}</td><td>${money(row.amount)}</td><td><span class="${badgeClass(row.paymentStatus)}">${esc(row.paymentStatus)}</span></td><td class="text-end"><button class="btn btn-outline-danger btn-sm" data-tanker-del="${esc(row.id)}"><i class="bi bi-trash"></i></button></td></tr>`).join('')
      : `<tr><td colspan="6" class="text-muted">No tanker entries.</td></tr>`;
    return `
      <div class="page-header">
        <div><h2>Water Management</h2><p class="text-muted mb-0">Municipal bill + Daily tanker tracking</p></div>
      </div>
      <div class="row g-3 mb-4">
        ${statCard('bi-droplet', 'blue', 'Municipal Bill', money(data.bills.total), `${data.bills.pendingCount} pending — ${esc(data.period)}`)}
        ${statCard('bi-droplet-half', 'blue', 'Tanker Expense', money(data.tankers.total), `${data.tankers.count} entries · ${Number(data.tankers.litres || 0).toLocaleString('en-IN')} L`)}
        ${statCard('bi-cash-stack', 'green', 'Total Water Expense', money(data.totalWaterExpense))}
      </div>
      <div class="card mb-4">
        <div class="card-body">
          <div class="d-flex justify-content-between align-items-center mb-3">
            <h5 class="card-title mb-0">Municipal Water Bill · ${esc(data.period)}</h5>
            <button class="btn btn-primary" id="bill-entry"><i class="bi bi-plus-lg"></i> Bill Entry</button>
          </div>
          <div class="table-responsive"><table class="table table-hover mb-0">
            <thead><tr><th>Month</th><th>Units</th><th>Amount</th><th>Status</th><th class="text-end">Action</th></tr></thead>
            <tbody>${billRows}</tbody></table></div>
        </div>
      </div>
      <div class="card">
        <div class="card-body">
          <div class="d-flex justify-content-between align-items-center mb-3">
            <h5 class="card-title mb-0">Daily Tanker Tracking</h5>
            <button class="btn btn-primary" id="tanker-entry"><i class="bi bi-plus-lg"></i> Tanker Entry</button>
          </div>
          <form id="tanker-form" class="mb-3" style="display:none">
            <div class="form-grid">
              <div class="field"><label class="form-label" for="t-date">Date</label><input class="form-control" id="t-date" name="entryDate" type="date" value="${today()}" /></div>
              <div class="field"><label class="form-label" for="t-size">Size (litres)</label><input class="form-control" id="t-size" name="tankerSize" type="number" value="10000" /></div>
              <div class="field"><label class="form-label" for="t-supplier">Supplier</label><input class="form-control" id="t-supplier" name="supplierName" /></div>
              <div class="field"><label class="form-label" for="t-driver">Driver</label><input class="form-control" id="t-driver" name="driverName" /></div>
              <div class="field"><label class="form-label" for="t-amount">Amount (₹)</label><input class="form-control" id="t-amount" name="amount" type="number" /></div>
              <div class="field"><label class="form-label" for="t-pay">Status</label><select class="form-select" id="t-pay" name="paymentStatus"><option>Paid</option><option selected>Pending</option></select></div>
            </div>
            <div class="modal-foot" style="justify-content:flex-start"><button class="btn btn-primary" type="submit">Add tanker</button></div>
          </form>
          <div class="table-responsive"><table class="table table-hover mb-0">
            <thead><tr><th>Date</th><th>Size</th><th>Supplier · Driver</th><th>Amount</th><th>Status</th><th class="text-end">Action</th></tr></thead>
            <tbody>${tankerRows}</tbody></table></div>
        </div>
      </div>`;
  },
  bind(root) {
    const tankerForm = root.querySelector('#tanker-form');
    root.querySelector('#tanker-entry').onclick = () => { tankerForm.style.display = tankerForm.style.display === 'none' ? '' : 'none'; };
    root.querySelector('#bill-entry').onclick = () => openForm('waterbills');
    root.querySelectorAll('[data-bill-edit]').forEach((b) => { b.onclick = () => { const row = (state.rows.waterbills || []).find((r) => r.id === b.dataset.billEdit); if (row) openForm('waterbills', row); }; });
    root.querySelectorAll('[data-bill-del]').forEach((b) => { b.onclick = async () => { if (!confirm('Delete this water bill?')) return; try { await api(`/api/admin/water-bills/${b.dataset.billDel}`, { method: 'DELETE' }); toast('Deleted'); render(); } catch (e) { toast(e.message, true); } }; });
    root.querySelectorAll('[data-tanker-del]').forEach((b) => { b.onclick = async () => { if (!confirm('Delete this tanker entry?')) return; try { await api(`/api/admin/tankers/${b.dataset.tankerDel}`, { method: 'DELETE' }); toast('Deleted'); render(); } catch (e) { toast(e.message, true); } }; });
    tankerForm.addEventListener('submit', async (event) => {
      event.preventDefault();
      try {
        await api('/api/admin/tankers', { method: 'POST', body: {
          entryDate: tankerForm.elements.entryDate.value,
          tankerSize: Number(tankerForm.elements.tankerSize.value || 0),
          supplierName: tankerForm.elements.supplierName.value,
          driverName: tankerForm.elements.driverName.value,
          amount: Number(tankerForm.elements.amount.value || 0),
          paymentStatus: tankerForm.elements.paymentStatus.value,
        }});
        toast('Tanker entry added'); render();
      } catch (error) { toast(error.message, true); }
    });
  },
};

const reports = {
  async html() {
    state.reportPeriod = state.reportPeriod || currentPeriod();
    const data = await api(`/api/admin/reports?period=${state.reportPeriod}`);
    state.reportPeriod = data.period;
    const inc = data.income || {};
    const exp = data.expenses || {};
    const line = (label, value) => `<tr><td>${esc(label)}</td><td class="text-end">${money(value)}</td></tr>`;
    const chartMonths = data.months || [];
    const chartMax = Math.max(1, ...chartMonths.flatMap((m) => [m.collected || 0, m.pending || 0]));
    const chartX = (i) => 46 + i * 58;
    const chartY = (v) => 180 - ((v || 0) / chartMax) * 150;
    const pointsOf = (key) => chartMonths.map((m, i) => `${chartX(i)},${chartY(m[key] || 0)}`).join(' ');
    const collectedArea = chartMonths.length
      ? `${pointsOf('collected')} ${chartX(chartMonths.length - 1)},180 ${chartX(0)},180`
      : '';
    const chartHtml = `<div class="card mb-4">
        <div class="card-body">
          <div class="d-flex justify-content-between align-items-center mb-3">
            <h5 class="card-title mb-0">Rent Collected vs Pending — ${esc(data.year)}</h5>
            <span class="text-muted"><span style="color:#2B6B57">&#9632;</span> Collected &nbsp; <span style="color:#D97706">&#9632;</span> Pending</span>
          </div>
          <svg viewBox="0 0 720 210" style="width:100%;height:auto" role="img" aria-label="Rent collected versus pending line chart">
            ${[30, 80, 130, 180].map((y) => `<line x1="40" x2="700" y1="${y}" y2="${y}" stroke="#e9edf3" stroke-width="1"/>`).join('')}
            ${collectedArea ? `<polygon points="${collectedArea}" fill="rgba(43,107,87,0.10)"/>` : ''}
            <polyline points="${pointsOf('collected')}" fill="none" stroke="#2B6B57" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"/>
            <polyline points="${pointsOf('pending')}" fill="none" stroke="#D97706" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"/>
            ${chartMonths.map((m, i) => `<circle cx="${chartX(i)}" cy="${chartY(m.collected || 0)}" r="3.5" fill="#fff" stroke="#2B6B57" stroke-width="2"><title>${esc(m.label)} Collected ${money(m.collected || 0)}</title></circle><circle cx="${chartX(i)}" cy="${chartY(m.pending || 0)}" r="3.5" fill="#fff" stroke="#D97706" stroke-width="2"><title>${esc(m.label)} Pending ${money(m.pending || 0)}</title></circle><text x="${chartX(i)}" y="202" text-anchor="middle" font-size="10" fill="#6c757d">${esc(String(m.label || '').slice(0, 3))}</text>`).join('')}
          </svg>
        </div>
      </div>`;
    return `
      <div class="page-header">
        <div><h2>Monthly Report — ${esc(data.periodLabel)}</h2><p class="text-muted mb-0">Income &amp; Expense Summary</p></div>
        <div class="d-flex gap-2 align-items-center">
          ${monthYearHtml('reports', data.period)}
          <button class="btn btn-outline-secondary" id="pdf" type="button"><i class="bi bi-download"></i> PDF Download</button>
        </div>
      </div>
      <div class="row g-3 mb-4">
        ${statCard('bi-cash-stack', 'green', 'Total Income', money(inc.totalIncome))}
        ${statCard('bi-receipt', 'red', 'Total Expense', money(exp.totalExpense))}
        ${statCard('bi-graph-up-arrow', 'green', 'Net Balance', money(data.netBalance), `Net Profit (${esc(data.periodLabel)})`)}
        ${statCard('bi-hourglass-split', 'amber', 'Overdue Rent', money(data.pendingAlert?.overdueRent ?? 0))}
      </div>
      ${chartHtml}
      <div class="row g-3">
        <div class="col-lg-6">
          <div class="card h-100"><div class="card-body">
            <h5 class="card-title mb-3">Income</h5>
            <div class="table-responsive"><table class="table table-sm mb-0"><tbody>
              ${line('Rent Billed', inc.rentBilled)}
              ${line('Rent Collected', inc.rentCollected)}
              ${line('Security Deposit (new)', inc.securityDepositNew)}
              <tr class="fw-bold"><td>Total Income</td><td class="text-end">${money(inc.totalIncome)}</td></tr>
            </tbody></table></div>
          </div></div>
        </div>
        <div class="col-lg-6">
          <div class="card h-100"><div class="card-body">
            <h5 class="card-title mb-3">Expenses</h5>
            <div class="table-responsive"><table class="table table-sm mb-0"><tbody>
              ${line('Staff Salary', exp.staffSalary)}
              ${line('Water (Municipal + Tanker)', exp.water)}
              ${line('Electricity', exp.electricity)}
              ${line('Maintenance & Repair', exp.maintenance)}
              ${line('Cleaning', exp.cleaning)}
              ${line('Other', exp.other)}
              <tr class="fw-bold"><td>Total Expense</td><td class="text-end">${money(exp.totalExpense)}</td></tr>
            </tbody></table></div>
          </div></div>
        </div>
      </div>
      <div class="card mt-3"><div class="card-body">
        <h5 class="card-title mb-3">Pending Alerts</h5>
        <div class="table-responsive"><table class="table table-sm mb-0"><tbody>
          ${line('Overdue Rent', data.pendingAlert?.overdueRent)}
          ${line('Water Tanker Pending', data.pendingAlert?.waterTankerPending)}
          ${line('Staff Salary Pending', data.pendingAlert?.staffSalaryPending)}
        </tbody></table></div>
      </div></div>`;
  },
  bind(root) {
    root.querySelector('#reports-view').onclick = () => { state.reportPeriod = readMonthYear('reports', currentPeriod()); render(); };
    root.querySelector('#pdf').onclick = () => window.print();
  },
};

/* ----------------------------- router ----------------------------- */

const NAV = [
  { section: 'Main' },
  { id: 'dashboard', label: 'Dashboard', icon: 'bi-speedometer2' },
  { section: 'Modules' },
  { id: 'flats', label: 'Flats', icon: 'bi-building' },
  { id: 'rent', label: 'Rent Collection', icon: 'bi-cash-stack' },
  { id: 'approvals', label: 'Payment Approvals', icon: 'bi-patch-check' },
  { id: 'lightBills', label: 'Light Bills', icon: 'bi-lightbulb' },
  { id: 'vacantFlats', label: 'Vacant Flats', icon: 'bi-door-open' },
  { id: 'staff', label: 'Staff', icon: 'bi-person-badge' },
  { id: 'water', label: 'Water', icon: 'bi-droplet-half' },
  { id: 'complaints', label: 'Complaints', icon: 'bi-tools' },
  { id: 'expenses', label: 'Expenses', icon: 'bi-receipt' },
  { id: 'parking', label: 'Parking', icon: 'bi-p-square' },
  { id: 'visitors', label: 'Visitors', icon: 'bi-box-arrow-in-right' },
  { id: 'vendors', label: 'Vendors', icon: 'bi-shop' },
  { id: 'dueDates', label: 'Rent Due Dates', icon: 'bi-calendar-check' },
  { id: 'notices', label: 'Notice Board', icon: 'bi-megaphone' },
  { section: 'Reports' },
  { id: 'reports', label: 'Monthly Report', icon: 'bi-bar-chart' },
  { section: 'Settings' },
  { id: 'users', label: 'Users & Access', icon: 'bi-person-lock' },
];

const PAGES = {
  dashboard,
  flats: resourceView('flats'),
  rent,
  approvals: paymentApprovals,
  lightBills,
  vacantFlats,
  dueDates,
  staff: resourceView('staff'),
  water,
  complaints,
  expenses: resourceView('expenses'),
  parking: resourceView('parking'),
  visitors,
  vendors: resourceView('vendors'),
  notices,
  reports,
  users: resourceView('users'),
};

const ROUTE_REDIRECTS = { members: 'users', owners: 'users', waterbills: 'water', tankers: 'water' };

function currentRoute() {
  const raw = (location.hash || '#/dashboard').replace('#/', '').split('?')[0];
  const id = ROUTE_REDIRECTS[raw] || raw;
  return PAGES[id] ? id : 'dashboard';
}

function paintNav(active) {
  document.getElementById('nav').innerHTML = NAV.map((item) =>
    item.section
      ? `<div class="nav-section">${esc(item.section)}</div>`
      : `<a href="#/${item.id}" class="nav-link${item.id === active ? ' active' : ''}">
           <i class="bi ${item.icon}"></i>${esc(item.label)}
         </a>`,
  ).join('');

  const current = NAV.find((item) => item.id === active);
  document.getElementById('topbar-title').textContent = current ? current.label : 'Dashboard';
  document.title = `${current ? current.label : 'Dashboard'} — Sadguru Building Management`;
}

/* Show how many member screenshots are waiting, next to Payment Approvals. */
async function refreshApprovalsBadge() {
  try {
    const data = await api('/api/admin/rent/approvals');
    const count = data.count ?? 0;
    const link = document.querySelector('.nav-link[href="#/approvals"]');
    if (!link) return;
    link.querySelector('.badge')?.remove();
    if (count > 0) {
      const badge = document.createElement('span');
      badge.className = 'badge bg-warning text-dark float-end';
      badge.textContent = String(count);
      link.appendChild(badge);
    }

    const notifBadge = document.getElementById('notif-badge');
    if (notifBadge) {
      const notifData = await api('/api/notifications');
      const unread = notifData.unreadCount ?? 0;
      notifBadge.textContent = String(unread);
      notifBadge.hidden = unread === 0;
    }

    const lightData = await api('/api/admin/light-bills');
    const lightCount = lightData.pending ?? 0;
    const lightLink = document.querySelector('.nav-link[href="#/lightBills"]');
    if (lightLink) {
      lightLink.querySelector('.badge')?.remove();
      if (lightCount > 0) {
        const lightBadge = document.createElement('span');
        lightBadge.className = 'badge bg-warning text-dark float-end';
        lightBadge.textContent = String(lightCount);
        lightLink.appendChild(lightBadge);
      }
    }
  } catch { /* the page itself still works without the badge */ }
}

async function render() {
  // Admin and owner both open this panel. Any other login goes back.
  if (!localStorage.getItem(TOKEN_KEY) || !['admin', 'owner'].includes(user()?.role)) {
    localStorage.removeItem(TOKEN_KEY);
    localStorage.removeItem(USER_KEY);
    location.replace('/admin/');
    return;
  }

  const route = currentRoute();
  paintNav(route);
  refreshApprovalsBadge();

  const view = document.getElementById('view');
  view.innerHTML = '<p class="text-muted">Loading…</p>';

  try {
    if (!state.options) state.options = await api('/api/admin/options');
    const page = PAGES[route];
    view.innerHTML = await page.html();
    if (page.bind) page.bind(view);
  } catch (error) {
    view.innerHTML = `<div class="alert alert-danger">${esc(error.message)}</div>
      <button class="btn btn-primary" id="retry">Try again</button>`;
    document.getElementById('retry').onclick = render;
  }
}

/* Notification shade for the panel (admin + owner): bell badge,
   center popup list, tap goes to the module. */
async function showNotificationsPanel() {
  let items = [];
  try {
    items = (await api('/api/notifications')).notifications ?? [];
  } catch {
    items = [];
  }
  document.getElementById('notif-overlay')?.remove();
  const overlay = document.createElement('div');
  overlay.id = 'notif-overlay';
  overlay.style.cssText =
    'position:fixed;inset:0;background:rgba(10,18,36,.55);display:flex;align-items:center;justify-content:center;padding:18px;z-index:9999';
  const routes = {
    rent_submitted: '#/approvals',
    lightbill_submitted: '#/lightBills',
    complaint_created: '#/complaints',
    leaving_submitted: '#/rent',
    notice_created: '#/notices',
  };
  overlay.innerHTML = `<div role="dialog" aria-modal="true" style="background:#fff;border-radius:20px;max-width:480px;width:100%;max-height:85vh;overflow:auto;padding:22px 20px 18px;box-shadow:0 18px 50px rgba(10,18,36,.35)">
      <div class="d-flex justify-content-between align-items-center">
        <strong style="font-size:17px">Notifications</strong>
        <span>
          <button type="button" class="btn btn-sm btn-outline-primary" id="notif-read-all">Mark all read</button>
          <button type="button" class="btn btn-sm btn-outline-secondary" id="notif-close">Close</button>
        </span>
      </div>
      <div style="margin-top:10px">
        ${items.length
          ? items.map((row) => `<div data-notif="${esc(row.id ?? '')}" data-type="${esc(row.type)}" style="padding:11px 2px;border-bottom:1px solid #eef1f6;cursor:pointer">
              <strong style="font-size:14px">${row.isRead ? '' : '● '}${esc(row.title)}</strong>
              <p style="margin:3px 0 0;line-height:1.45">${esc(row.body ?? '')}</p>
              <p class="text-muted small" style="margin:3px 0 0">${esc(String(row.createdAt ?? '').slice(0, 10))}</p>
            </div>`).join('')
          : '<p class="text-muted">No notifications yet.</p>'}
      </div>
    </div>`;
  overlay.addEventListener('click', (event) => {
    if (event.target === overlay) overlay.remove();
  });
  overlay.querySelector('#notif-close').addEventListener('click', () => overlay.remove());
  overlay.querySelector('#notif-read-all').addEventListener('click', async () => {
    try {
      await api('/api/notifications/read-all', { method: 'POST', body: {} });
    } catch {
      /* badge refresh below still runs */
    }
    overlay.remove();
    refreshApprovalsBadge();
  });
  for (const node of overlay.querySelectorAll('[data-notif]')) {
    node.addEventListener('click', async () => {
      const id = node.dataset.notif;
      if (id) {
        try {
          await api(`/api/notifications/${id}/read`, { method: 'POST', body: {} });
        } catch {
          /* navigation matters more */
        }
      }
      overlay.remove();
      refreshApprovalsBadge();
      const route = routes[node.dataset.type];
      if (route) location.hash = route;
    });
  }
  document.body.appendChild(overlay);
}

function init() {
  const me = user();
  document.getElementById('who').textContent = me ? `${me.fullName} · ${me.email}` : 'Admin';

  document.getElementById('notif-bell')?.addEventListener('click', showNotificationsPanel);

  document.getElementById('logout').onclick = () => {
    localStorage.removeItem(TOKEN_KEY);
    localStorage.removeItem(USER_KEY);
    location.replace('/admin/');
  };

  window.addEventListener('hashchange', render);
  render();
}

init();
