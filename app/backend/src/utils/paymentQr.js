import { getSetting } from '../models/setting.model.js';

/**
 * Two separate UPI payment QRs. QR 1 keeps the old setting key so
 * existing apps keep working; QR 2 is new. The admin/owner manually
 * selects QR 1 or QR 2 for each flat, and that flat's members see
 * only the selected QR. There is no automatic split.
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

/**
 * The slot a flat uses: the slot the admin/owner selected for it.
 * Old flats without a selection default to QR 1 (the migration
 * backfills them to '1', so this is only a safety net).
 */
export function effectiveQrSlot(flat) {
  return normalizeQrSlot(flat?.payment_qr_slot) ?? 1;
}

/**
 * The QR one flat's members must see: only the selected QR, never
 * the other one. Null when that QR is not uploaded yet.
 */
export function paymentQrForFlat(flat) {
  const slot = effectiveQrSlot(flat);
  const urls = paymentQrUrls();
  return {
    slot,
    assignedSlot: normalizeQrSlot(flat?.payment_qr_slot),
    url: urls[slot] ?? null,
    shownSlot: slot,
  };
}
