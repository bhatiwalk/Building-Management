import { ApiError, clearSession, getNotices, getSummary } from './api.js';
import { bindPaymentCard, paymentCardHtml } from './payment-card.js';
import { esc, fmtDate, initials, initNotificationBell, markTab, money, requireLogin, showCenterPopup } from './ui.js';
import { dayLine } from './countdown.js';

const user = requireLogin('tenant');
markTab('home');
initNotificationBell();

if (user) {
  document.getElementById('who').textContent = user.fullName;
  document.getElementById('avatar').textContent = initials(user.fullName);
}

function fill(summary) {
  const { tenant, flat, currentRent, currentPeriodLabel, noticesCount, openComplaints } = summary;

  document.getElementById('who').textContent = tenant.name;
  document.getElementById('avatar').textContent = initials(tenant.name);
  document.getElementById('flat-pill').textContent = `Flat ${flat.flatNumber} · ${flat.flatType}`;

  const awaiting = Boolean(currentRent.submittedAt) && currentRent.status !== 'Paid';
  const prevTotal = summary.previousUnpaidTotal ?? 0;
  const prevText = prevTotal > 0
    ? ` · + Last month unpaid ${money(prevTotal)} · Total ${money(summary.totalDueAmount ?? currentRent.amount + prevTotal)}`
    : '';
  document.getElementById('rent-label').textContent = `Rent for ${currentPeriodLabel}`;
  document.getElementById('rent-amount').textContent = money(currentRent.amount);
  document.getElementById('rent-sub').textContent = (currentRent.status === 'Paid'
    ? `Rent collected${currentRent.paidDate ? ` on ${fmtDate(currentRent.paidDate)}` : ''}`
    : awaiting
      ? 'Payment submitted · waiting for approval'
      : (dayLine(currentRent) ?? '')) + prevText;

  document.getElementById('rent-checkin').textContent = flat.checkInDate
    ? `Check-in date ${fmtDate(flat.checkInDate)}`
    : 'Check-in date not set';

  const chip = document.getElementById('rent-status');
  chip.textContent = awaiting ? 'Awaiting approval' : currentRent.status;
  chip.className = `chip ${awaiting ? 'pending' : currentRent.status.toLowerCase()}`;

  document.getElementById('payment-card').innerHTML = paymentCardHtml(currentRent, summary.paymentQrUrl);
  bindPaymentCard(currentRent, summary.paymentQrUrl, load);

  document.getElementById('notices-count').textContent = noticesCount;
  document.getElementById('complaints-count').textContent = openComplaints;
}

async function load() {
  try {
    fill(await getSummary());

    const data = await getNotices();
    const latest = data.notices[0];
    const node = document.getElementById('latest-notice');

    node.innerHTML = latest
      ? `<div class="r1"><strong>${esc(latest.title)}</strong>${latest.isPinned ? '<span class="badge pending">Pinned</span>' : ''}</div>
         <p>${esc(latest.content)}</p>
         <p class="meta">${esc(fmtDate(latest.date))}</p>`
      : '<p class="muted">No notices yet.</p>';

    node.style.cursor = latest ? 'pointer' : '';
    node.onclick = latest
      ? () => showCenterPopup(`
          <div class="r1">
            <strong style="font-size:17px">${esc(latest.title)}</strong>
            ${latest.isPinned ? '<span class="badge pending">Pinned</span>' : ''}
          </div>
          <p class="meta" style="margin-top:8px">${esc(fmtDate(latest.date))}</p>
          <p style="margin-top:12px;line-height:1.55">${esc(latest.content)}</p>
          <button class="btn" data-popup-close style="width:100%;margin-top:18px">Close</button>
        `)
      : null;
  } catch (error) {
    if (error instanceof ApiError && error.status === 401) {
      clearSession();
      location.replace('/');
      return;
    }
    document.getElementById('rent-sub').textContent =
      error instanceof ApiError ? error.message : 'Could not load your data';
  }
}

load();
