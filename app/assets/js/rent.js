import { ApiError, clearSession, getRent } from './api.js';
import { bindPaymentCard, paymentCardHtml } from './payment-card.js';
import { badge, esc, fill, fmtDate, initials, initNotificationBell, markTab, money, requireLogin } from './ui.js';
import { dayLine } from './countdown.js';

const user = requireLogin('tenant');
markTab('rent');
initNotificationBell();

if (user) {
  fill('who', user.fullName);
  fill('avatar', initials(user.fullName));
}

const yearSelect = document.getElementById('year');
const thisYear = new Date().getFullYear();
yearSelect.innerHTML = [thisYear, thisYear - 1, thisYear - 2]
  .map((year) => `<option value="${year}">${year}</option>`)
  .join('');

async function load(year) {
  const list = document.getElementById('payments');
  list.innerHTML = '<p class="empty">Loading…</p>';

  try {
    const data = await getRent(year);

    fill('paid', money(data.paid));
    fill('pending', money(data.pending));
    fill('monthly', money(data.monthlyRent));
    fill('deposit', money(data.securityDeposit));
    fill('flat-line', `Flat ${data.flatNumber}`);
    fill('checkin', data.checkInDate ? fmtDate(data.checkInDate) : 'Not set');

    list.innerHTML = data.payments.length
      ? data.payments.map((row) => {
          const awaiting = Boolean(row.submittedAt) && row.status !== 'Paid';
          const sub = row.status === 'Paid'
            ? `Rent collected${row.paidDate ? ` · ${esc(fmtDate(row.paidDate))}` : ''}`
            : awaiting
              ? 'Payment submitted · waiting for approval'
              : esc(dayLine(row) ?? '');
          return `
          <div class="item">
            <div class="r1">
              <strong>${esc(row.month)}</strong>
              ${badge(awaiting ? 'Awaiting approval' : row.status)}
            </div>
            <div class="r1" style="margin-top:6px">
              <span class="muted">${money(row.amount)}</span>
              <span class="meta">${sub}</span>
            </div>
            ${row.receiptNo ? `<p class="meta">Receipt ${esc(row.receiptNo)}</p>` : ''}
            ${paymentCardHtml(row, data.paymentQrUrl)}
          </div>`;
        }).join('')
      : '<p class="empty">No rent records for this year.</p>';

    data.payments.forEach((row) => bindPaymentCard(row, data.paymentQrUrl, () => load(year)));
  } catch (error) {
    if (error instanceof ApiError && error.status === 401) {
      clearSession();
      location.replace('/');
      return;
    }
    list.innerHTML = `<p class="empty">${esc(error.message)}</p>`;
  }
}

yearSelect.addEventListener('change', () => load(Number(yearSelect.value)));
load(thisYear);
