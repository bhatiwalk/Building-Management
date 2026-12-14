import { ApiError, clearSession, createComplaint, getComplaints } from './api.js';
import { badge, esc, fill, fmtDate, initials, initNotificationBell, markTab, requireLogin, showCenterPopup, toast } from './ui.js';

const user = requireLogin('tenant');
markTab('complaints');
initNotificationBell();

if (user) {
  fill('who', user.fullName);
  fill('avatar', initials(user.fullName));
}

const list = document.getElementById('list');
const panel = document.getElementById('form-panel');
const form = document.getElementById('complaint-form');
const formError = document.getElementById('form-error');
const submit = document.getElementById('submit');

document.getElementById('toggle-form').onclick = () => {
  panel.hidden = !panel.hidden;
  if (!panel.hidden) document.getElementById('description').focus();
};

function render(complaints) {
  list.innerHTML = complaints.length
    ? complaints.map((row, index) => `
        <div class="item" data-idx="${index}" style="cursor:pointer">
          <div class="r1">
            <strong>${esc(row.category)}</strong>
            ${badge(row.status)}
          </div>
          <p>${esc(row.description)}</p>
          <p class="meta">${badge(row.priority)} · ${esc(fmtDate(row.createdAt))}</p>
        </div>`).join('')
    : '<p class="empty">No complaints yet. Use "New complaint" to send one.</p>';

  for (const item of list.querySelectorAll('.item[data-idx]')) {
    item.addEventListener('click', () => {
      const row = complaints[Number(item.dataset.idx)];
      if (!row) return;
      showCenterPopup(`
        <div class="r1">
          <strong style="font-size:17px">${esc(row.category)}</strong>
          ${badge(row.status)}
        </div>
        <p class="meta" style="margin-top:8px">${row.flatNumber ? `Flat ${esc(row.flatNumber)} · ` : ''}${badge(row.priority)} · ${esc(fmtDate(row.createdAt))}</p>
        <p class="panel-label" style="margin-top:14px">Description</p>
        <p style="margin-top:6px;line-height:1.5">${esc(row.description)}</p>
        <button class="btn" data-popup-close style="width:100%;margin-top:18px">Close</button>
      `);
    });
  }
}

async function load() {
  try {
    const data = await getComplaints();
    render(data.complaints);
  } catch (error) {
    if (error instanceof ApiError && error.status === 401) {
      clearSession();
      location.replace('/');
      return;
    }
    list.innerHTML = `<p class="empty">${esc(error.message)}</p>`;
  }
}

form.addEventListener('submit', async (event) => {
  event.preventDefault();
  formError.hidden = true;
  document.querySelectorAll('.field-error').forEach((node) => { node.textContent = ''; });

  const payload = {
    category: document.getElementById('category').value,
    priority: document.getElementById('priority').value,
    description: document.getElementById('description').value.trim(),
  };

  if (payload.description.length < 5) {
    document.getElementById('description-error').textContent = 'Write at least 5 characters';
    return;
  }

  submit.disabled = true;
  submit.textContent = 'Sending…';

  try {
    await createComplaint(payload);
    form.reset();
    panel.hidden = true;
    toast('Complaint sent');
    await load();
  } catch (error) {
    const fields = error instanceof ApiError ? error.details?.fields ?? {} : {};
    let shown = false;
    for (const [key, message] of Object.entries(fields)) {
      const node = document.getElementById(`${key}-error`);
      if (node) {
        node.textContent = message;
        shown = true;
      }
    }
    if (!shown) {
      formError.textContent = error.message || 'Could not send the complaint';
      formError.hidden = false;
    }
  } finally {
    submit.disabled = false;
    submit.textContent = 'Send complaint';
  }
});

load();
