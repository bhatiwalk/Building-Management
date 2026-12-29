import { getSetting } from '../models/setting.model.js';
import { listAll } from '../models/flat.model.js';

/**
 * Two UPI payment QRs. QR 1 keeps the old setting key so existing
 * apps keep working; QR 2 is new. A flat's assigned slot decides
 * which QR its members see. No assignment means the automatic
 * half-half split: the first half of the active flats (flat-number
 * order) gets QR 1, the rest gets QR 2.
 */
export const QR_SETTING_KEYS = { 1: 'payment_qr_url', 2: 'payment_qr_url_2' };

export function normalizeQrSlot(value) {
  const slot = String(value ?? '').trim();
  return slot === '1' || slot === '2' ? Number(slot) : null;
}

export function paymentQrUrls() {
  return {
    1: getSetting(QR_SETTING_KEYS[1]),
    2: getSetting(QR_SETTING_KEYS[2]),
  };
}

export function getPaymentQrs() {
  const urls = paymentQrUrls();
  return {
    paymentQrUrl: urls[1] ?? null,
    paymentQr2Url: urls[2] ?? null,
    paymentQrUrls: { qr1: urls[1] ?? null, qr2: urls[2] ?? null },
  };
}

/** The slot a flat effectively uses: its own assignment, else half-half. */
export function effectiveQrSlot(flat, allFlats = null) {
  if (!flat) return 1;
  const assigned = normalizeQrSlot(flat.payment_qr_slot);
  if (assigned) return assigned;

  const rows = allFlats ?? listAll();
  const active = rows.filter((row) => row.status === 'Active');
  const pool = active.some((row) => row.flat_number === flat.flat_number) ? active : rows;
  const index = pool.findIndex((row) => row.flat_number === flat.flat_number);
  if (index < 0) return 1;
  return index < Math.ceil(pool.length / 2) ? 1 : 2;
}

/**
 * The QR one flat's members must see. Falls back to the other QR
 * when the assigned one is not uploaded yet, so nobody is left
 * without a QR.
 */
export function paymentQrForFlat(flat, allFlats = null) {
  const slot = effectiveQrSlot(flat, allFlats);
  const urls = paymentQrUrls();
  const shownSlot = urls[slot] ? slot : (urls[2] && slot === 1 ? 2 : urls[1] ? 1 : slot);
  return {
    slot,
    assignedSlot: normalizeQrSlot(flat?.payment_qr_slot),
    url: urls[shownSlot] ?? urls[1] ?? urls[2] ?? null,
    shownSlot,
  };
}
