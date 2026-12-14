import { ApiError, clearSession, getProfile } from './api.js';
import { esc, fill, fmtDate, initials, initNotificationBell, logout, markTab, money, requireLogin, toast } from './ui.js';

const user = requireLogin();
markTab('profile');
initNotificationBell();

if (user) {
  fill('who', user.fullName);
  fill('avatar', initials(user.fullName));
}

document.getElementById('logout').onclick = logout;

async function load() {
  try {
    const data = await getProfile();
    const { tenant, flat } = data;

    fill('name', tenant.name);
    fill('email', tenant.email);
    fill('phone', tenant.phone ?? '—');
    fill('flat-pill', `Flat ${flat.flatNumber} · ${flat.flatType}`);
    fill('flat-number', flat.flatNumber);
    fill('flat-type', flat.flatType);
    fill('flat-members', flat.members ?? '—');
    fill('flat-rent', money(flat.monthlyRent));
    fill('flat-deposit', money(flat.securityDeposit));
    fill('flat-checkin', fmtDate(flat.checkInDate));
    fill('flat-lease', fmtDate(flat.leaseEndDate));
    fill('flat-emergency', flat.emergencyContact ?? '—');
  } catch (error) {
    if (error instanceof ApiError && error.status === 401) {
      clearSession();
      location.replace('/');
      return;
    }
    toast(error.message || 'Could not load the profile', true);
  }
}

load();
