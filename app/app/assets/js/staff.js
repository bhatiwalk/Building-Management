import {
  ApiError,
  addTanker,
  addVisitor,
  checkoutVisitor,
  clearSession,
  getBuildingFlats,
  getCaretakerComplaints,
  deleteMyLightBill,
  getCaretakerSummary,
  getMyLightBills,
  getTankers,
  getVisitors,
  setComplaintStatus,
  uploadLightBill,
} from './api.js';
import { badge, esc, fill, fmtDate, initials, initNotificationBell, logout, money, requireLogin, toast } from './ui.js';

requireLogin('caretaker');
document.getElementById('logout').onclick = logout;
initNotificationBell({
  complaint_created: '/staff.html',
  complaint_status: '/staff.html',
  lightbill_approved: '/staff.html',
  lightbill_rejected: '/staff.html',
  notice_created: '/staff.html',
  vacant_flat: '/staff.html',
});

const $ = (id) => document.getElementById(id);

/* ------------------------------ tabs ------------------------------ */

for (const button of document.querySelectorAll('#tabs button')) {
  button.onclick = () => {
    for (const other of document.querySelectorAll('#tabs button')) {
      other.classList.toggle('is-on', other === button);
    }
    for (const section of ['today', 'complaints', 'visitors', 'tanker', 'lightbill']) {
      $(`view-${section}`).hidden = section !== button.dataset.view;
    }
    if (button.dataset.view === 'complaints') loadComplaints();
    if (button.dataset.view === 'visitors') loadVisitors();
    if (button.dataset.view === 'tanker') loadTankers();
    if (button.dataset.view === 'lightbill') loadMyLightBills();
  };
}

/* ----------------------------- today ----------------------------- */

function stat(label, value) {
  return `<div class="stat"><p class="label">${esc(label)}</p><p class="value">${esc(value)}</p></div>`;
}

function complaintItem(row, withStatus = false) {
  return `<div class="item">
    <div class="r1">
      <strong>Flat ${esc(row.flatNumber)} · ${esc(row.category)}</strong>
      ${badge(row.priority)}
    </div>
    <p>${esc(row.description)}</p>
    <p class="meta">${esc(fmtDate(row.createdAt))} · ${badge(row.status)}</p>
    ${withStatus ? `<select class="input" data-status="${esc(row.id)}" style="margin-top:8px;padding:8px 10px">
        ${['Open', 'In Progress', 'Closed'].map((status) => `<option ${status === row.status ? 'selected' : ''}>${status}</option>`).join('')}
      </select>` : ''}
  </div>`;
}

async function loadToday() {
  try {
    const data = await getCaretakerSummary();

    fill('who', data.staff.name);
    fill('avatar', initials(data.staff.name));
    fill('role-pill', `${data.staff.role} · ${data.staff.employmentType ?? 'Staff'}`);

    $('today-stats').innerHTML = [
      stat('Open complaints', data.complaints.open),
      stat('Visitors inside', data.visitorsInside.length),
      stat('Visitors today', data.visitorsToday),
      stat('Flats', `${data.flats.occupied}/${data.flats.total}`),
    ].join('');

    $('tanker-month').innerHTML = `
      <div class="amount-row">
        <p class="amount" style="font-size:22px">${money(data.tankersThisMonth.amount)}</p>
        <span class="badge pending">${data.tankersThisMonth.count} tankers</span>
      </div>
      <p class="sub">${esc(data.periodLabel)}</p>`;

    $('today-complaints').innerHTML = data.complaintList.length
      ? data.complaintList.map((row) => complaintItem(row)).join('')
      : '<p class="empty">No complaints right now.</p>';

    $('today-notices').innerHTML = data.notices.length
      ? data.notices.map((row) => `<div class="item"><strong>${esc(row.title)}</strong><p>${esc(row.content)}</p><p class="meta">${esc(fmtDate(row.date))}</p></div>`).join('')
      : '<p class="empty">No notices.</p>';
  } catch (error) {
    if (error instanceof ApiError && error.status === 401) {
      clearSession();
      location.replace('/');
      return;
    }
    $('today-complaints').innerHTML = `<p class="empty">${esc(error.message)}</p>`;
  }
}

/* --------------------------- complaints --------------------------- */

async function loadComplaints() {
  const list = $('complaints-list');
  list.innerHTML = '<p class="empty">Loading…</p>';

  try {
    const data = await getCaretakerComplaints();
    list.innerHTML = data.complaints.length
      ? data.complaints.map((row) => complaintItem(row, true)).join('')
      : '<p class="empty">No complaints.</p>';

    for (const select of list.querySelectorAll('[data-status]')) {
      select.onchange = async () => {
        try {
          await setComplaintStatus(select.dataset.status, select.value);
          toast('Complaint updated');
          loadToday();
        } catch (error) {
          toast(error.message, true);
        }
      };
    }
  } catch (error) {
    list.innerHTML = `<p class="empty">${esc(error.message)}</p>`;
  }
}

/* ---------------------------- visitors ---------------------------- */

async function loadVisitors() {
  const list = $('visitors-list');
  list.innerHTML = '<p class="empty">Loading…</p>';

  try {
    const data = await getVisitors();
    list.innerHTML = data.visitors.length
      ? data.visitors.slice(0, 40).map((row) => `<div class="item">
          <div class="r1">
            <strong>${esc(row.name)}</strong>
            ${row.isInside ? '<span class="badge pending">Inside</span>' : '<span class="badge closed">Out</span>'}
          </div>
          <p>${esc(row.purpose ?? 'Visit')}${row.flatNumber ? ` · Flat ${esc(row.flatNumber)}` : ''}</p>
          <p class="meta">In ${esc(String(row.checkIn).replace('T', ' ').slice(0, 16))}${row.checkOut ? ` · Out ${esc(String(row.checkOut).replace('T', ' ').slice(0, 16))}` : ''}</p>
          ${row.isInside ? `<button class="ghost" style="height:40px;margin-top:8px" data-out="${esc(row.id)}">Check out</button>` : ''}
        </div>`).join('')
      : '<p class="empty">No visitors today.</p>';

    for (const button of list.querySelectorAll('[data-out]')) {
      button.onclick = async () => {
        try {
          await checkoutVisitor(button.dataset.out);
          toast('Checked out');
          loadVisitors();
          loadToday();
        } catch (error) {
          toast(error.message, true);
        }
      };
    }
  } catch (error) {
    list.innerHTML = `<p class="empty">${esc(error.message)}</p>`;
  }
}

async function loadFlatOptions() {
  try {
    const data = await getBuildingFlats();
    $('v-flat').innerHTML = ['<option value="">—</option>']
      .concat(data.flats.map((flat) => `<option value="${esc(flat.flatNumber)}">Flat ${esc(flat.flatNumber)}</option>`))
      .join('');
  } catch {
    /* the flat list is optional */
  }
}

$('visitor-form').addEventListener('submit', async (event) => {
  event.preventDefault();
  $('visitor-error').hidden = true;
  $('v-name-error').textContent = '';

  const name = $('v-name').value.trim();
  if (!name) {
    $('v-name-error').textContent = 'Visitor name is required';
    return;
  }

  const button = $('visitor-submit');
  button.disabled = true;

  try {
    await addVisitor({
      name,
      phone: $('v-phone').value.trim(),
      flatNumber: $('v-flat').value,
      purpose: $('v-purpose').value.trim(),
    });
    $('visitor-form').reset();
    toast('Visitor added');
    loadVisitors();
    loadToday();
  } catch (error) {
    $('visitor-error').textContent = error.message;
    $('visitor-error').hidden = false;
  } finally {
    button.disabled = false;
  }
});

/* ----------------------------- tankers ----------------------------- */

function tankerItem(row) {
  return `<div class="item">
    <div class="r1">
      <strong>${esc(row.entryDate)} · ${esc(row.tankerSize)} L</strong>
      ${badge(row.paymentStatus)}
    </div>
    <p>${esc(row.supplierName ?? '—')}${row.driverName ? ` · ${esc(row.driverName)}` : ''}</p>
    <p class="meta">${money(row.amount)}</p>
  </div>`;
}

async function loadTankers() {
  const list = $('tankers-list');
  list.innerHTML = '<p class="empty">Loading…</p>';

  try {
    const data = await getTankers();
    list.innerHTML = data.tankers.length
      ? data.tankers.map(tankerItem).join('')
      : '<p class="empty">No tanker entries.</p>';
  } catch (error) {
    list.innerHTML = `<p class="empty">${esc(error.message)}</p>`;
  }
}

$('t-date').value = new Date().toISOString().slice(0, 10);

$('tanker-form').addEventListener('submit', async (event) => {
  event.preventDefault();
  $('tanker-error').hidden = true;

  const button = $('tanker-submit');
  button.disabled = true;

  try {
    await addTanker({
      entryDate: $('t-date').value,
      tankerSize: Number($('t-size').value || 0),
      supplierName: $('t-supplier').value.trim(),
      amount: Number($('t-amount').value || 0),
      paymentStatus: $('t-pay').value,
    });
    $('tanker-form').reset();
    $('t-date').value = new Date().toISOString().slice(0, 10);
    toast('Tanker added');
    loadTankers();
    loadToday();
  } catch (error) {
    $('tanker-error').textContent = error.message;
    $('tanker-error').hidden = false;
  } finally {
    button.disabled = false;
  }
});

/* ---------------------------- light bills ---------------------------- */

async function loadMyLightBills() {
  const list = $('lightbills-list');
  list.innerHTML = '<p class="empty">Loading…</p>';

  try {
    const data = await getMyLightBills();
    list.innerHTML = data.lightBills.length
      ? data.lightBills.map((row) => `<div class="item">
          <div class="r1">
            <strong>${esc(fmtDate(row.createdAt))}</strong>
            ${badge(row.status)}
          </div>
          <a href="${esc(row.imageUrl)}" target="_blank" rel="noopener"><img src="${esc(row.imageUrl)}" alt="Light bill photo" style="width:100%;height:150px;object-fit:cover;border-radius:10px;margin-top:8px" onerror="this.outerHTML='<p class=\\'meta\\'>Photo is not available.</p>'"></a>
          ${row.note ? `<p class="meta" style="margin-top:6px">${esc(row.note)}</p>` : ''}
          ${row.status === 'Pending' ? `<button class="ghost" style="height:40px;margin-top:8px" data-lb-del="${esc(row.id)}">Delete upload</button>` : ''}
        </div>`).join('')
      : '<p class="empty">No light bill photos uploaded yet.</p>';

    for (const button of list.querySelectorAll('[data-lb-del]')) {
      button.onclick = async () => {
        if (!confirm('Delete this upload?')) return;
        try {
          await deleteMyLightBill(button.dataset.lbDel);
          toast('Deleted');
          loadMyLightBills();
        } catch (error) {
          toast(error.message, true);
        }
      };
    }
  } catch (error) {
    list.innerHTML = `<p class="empty">${esc(error.message)}</p>`;
  }
}

$('lb-file').addEventListener('change', () => {
  const file = $('lb-file').files && $('lb-file').files[0];
  const preview = $('lb-preview');
  if (!file) return;
  if (file.size > 3 * 1024 * 1024) {
    $('lb-file-error').textContent = 'Photo is too large. Keep it under 3 MB.';
    preview.style.display = 'none';
    return;
  }
  $('lb-file-error').textContent = '';
  preview.src = URL.createObjectURL(file);
  preview.style.display = 'block';
});

$('lightbill-form').addEventListener('submit', async (event) => {
  event.preventDefault();
  $('lb-error').hidden = true;
  $('lb-msg').textContent = '';

  const file = $('lb-file').files && $('lb-file').files[0];
  if (!file) {
    $('lb-file-error').textContent = 'Choose the light bill photo first.';
    return;
  }
  if (file.size > 3 * 1024 * 1024) {
    $('lb-file-error').textContent = 'Photo is too large. Keep it under 3 MB.';
    return;
  }

  const button = $('lb-submit');
  button.disabled = true;
  button.textContent = 'Uploading…';
  try {
    await uploadLightBill(file, $('lb-note').value.trim());
    $('lightbill-form').reset();
    $('lb-preview').style.display = 'none';
    $('lb-msg').textContent = 'Light bill uploaded. Waiting for approval.';
    toast('Light bill uploaded');
    loadMyLightBills();
    loadToday();
  } catch (error) {
    $('lb-error').textContent = error.message;
    $('lb-error').hidden = false;
  } finally {
    button.disabled = false;
    button.textContent = 'Upload light bill';
  }
});

loadFlatOptions();
loadToday();
