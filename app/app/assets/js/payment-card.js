import { ApiError, payRent } from './api.js';
import { esc, money } from './ui.js';

const DEMO_QR = '/uploads/qr/demo-rent-qr.png';

function screenshotBlock(row, note) {
  if (!row.screenshotUrl) return '';
  return `<a href="${esc(row.screenshotUrl)}" target="_blank" rel="noopener"><img src="${esc(row.screenshotUrl)}" alt="Payment screenshot" style="width:100%;height:160px;object-fit:cover;border-radius:10px;margin-top:10px" onerror="this.outerHTML='<p class=\\'meta\\'>Screenshot is not available.</p>'"></a><p class="meta" style="margin-top:6px">${note}</p>`;
}

function qrBlock(row, qrUrl) {
  const qr = qrUrl || row.paymentQrUrl || DEMO_QR;
  const label = row.paymentQrLabel ? ` - ${esc(row.paymentQrLabel)}` : '';
  return `
      <p class="panel-label" style="margin-top:14px">Payment QR (UPI)${label}</p>
      <div style="text-align:center;margin-top:8px">
        <a href="${esc(qr)}" target="_blank" rel="noopener">
          <img src="${esc(qr)}" alt="UPI QR code" style="width:140px;height:140px;object-fit:contain" onerror="this.onerror=null;this.src='${DEMO_QR}'">
        </a>
        <p class="meta" style="margin-top:6px">Scan to pay next month's rent. Tap the QR to open it.</p>
      </div>`;
}

function paidCard(row, qrUrl) {
  return `
    <section class="panel" style="margin-top:12px">
      <p class="panel-label">Rent collected successfully</p>
      <p style="margin-top:8px"><strong>${money(row.amount)} · ${esc(row.month)}</strong></p>
      <p class="meta" style="margin-top:4px">${row.paidDate ? `Paid on ${esc(row.paidDate)}` : ''}${row.method ? ` · ${esc(row.method)}` : ''}</p>
      ${row.receiptNo ? `<p class="meta" style="margin-top:4px">Receipt ${esc(row.receiptNo)}</p>` : ''}
      ${screenshotBlock(row, 'Your payment screenshot. Tap to open it.')}
      ${qrBlock(row, qrUrl)}
    </section>`;
}

function awaitingCard(row, qrUrl) {
  const sent = row.submittedAt ? String(row.submittedAt).slice(0, 10) : '';
  return `
    <section class="panel" style="margin-top:12px">
      <p class="panel-label">Payment submitted</p>
      <p style="margin-top:8px"><strong>${money(row.amount)} · ${esc(row.month)}</strong></p>
      <p class="meta" style="margin-top:4px">${sent ? `Sent on ${esc(sent)}` : ''}${row.method ? ` · ${esc(row.method)}` : ''}</p>
      <p class="meta" style="margin-top:8px">Waiting for the building office to approve your payment. Your rent will show as collected after approval.</p>
      ${screenshotBlock(row, 'Your payment screenshot. Tap to open it.')}
      ${qrBlock(row, qrUrl)}
    </section>`;
}

export function paymentCardHtml(row, qrUrl) {
  if (!row) return '';
  if (row.status === 'Paid') return paidCard(row, qrUrl);
  if (row.submittedAt) return awaitingCard(row, qrUrl);

  const qr = qrUrl || row.paymentQrUrl || DEMO_QR;
  return `
    <section class="panel" style="margin-top:12px">
      <p class="panel-label">Pay rent</p>
      <p style="margin-top:8px"><strong>${money(row.amount)} · ${esc(row.month)}</strong></p>
      <div style="display:flex;align-items:center;gap:8px;margin-top:10px">
        <span class="chip pending">UPI</span>
        <span class="meta">${esc(row.paymentQrLabel || 'UPI QR')}</span>
      </div>
      <div style="text-align:center;margin-top:12px">
        <a href="${esc(qr)}" target="_blank" rel="noopener">
          <img src="${esc(qr)}" alt="UPI QR code" style="width:200px;height:200px;object-fit:contain" onerror="this.onerror=null;this.src='${DEMO_QR}'">
        </a>
        <p class="meta" style="margin-top:6px">Tap the QR to open it. Scan and pay.</p>
      </div>
      <p class="panel-label" style="margin-top:14px">Payment screenshot</p>
      <input type="file" accept="image/png,image/jpeg,image/webp" class="input" id="pay-file-${esc(row.period)}" style="margin-top:8px">
      <p class="meta" style="margin-top:4px">PNG, JPG or WebP, up to 3 MB.</p>
      <img id="pay-preview-${esc(row.period)}" alt="" style="display:none;width:100%;height:160px;object-fit:cover;border-radius:10px;margin-top:10px">
      <p class="meta" id="pay-msg-${esc(row.period)}" style="margin-top:8px"></p>
      <button type="button" class="btn" id="pay-btn-${esc(row.period)}" style="margin-top:10px;width:100%">Submit payment</button>
    </section>`;
}

export function bindPaymentCard(row, qrUrl, onPaid) {
  if (!row || row.status === 'Paid' || row.submittedAt) return;
  const file = document.getElementById(`pay-file-${row.period}`);
  const preview = document.getElementById(`pay-preview-${row.period}`);
  const msg = document.getElementById(`pay-msg-${row.period}`);
  const btn = document.getElementById(`pay-btn-${row.period}`);
  if (!file || !btn) return;

  file.addEventListener('change', () => {
    const f = file.files && file.files[0];
    if (!f || !preview) return;
    preview.src = URL.createObjectURL(f);
    preview.style.display = 'block';
    if (msg) msg.textContent = f.name;
  });

  btn.addEventListener('click', async () => {
    const f = file.files && file.files[0];
    if (!f) {
      if (msg) msg.textContent = 'Choose a payment screenshot first.';
      return;
    }
    if (f.size > 3 * 1024 * 1024) {
      if (msg) msg.textContent = 'Screenshot is too large. Keep it under 3 MB.';
      return;
    }
    btn.disabled = true;
    btn.textContent = 'Sending…';
    try {
      await payRent(row.period, f);
      if (msg) msg.textContent = 'Payment submitted. Thank you.';
      if (typeof onPaid === 'function') onPaid();
    } catch (error) {
      btn.disabled = false;
      btn.textContent = 'Submit payment';
      if (msg) msg.textContent = error instanceof ApiError ? error.message : 'Could not submit. Try again.';
    }
  });
}
