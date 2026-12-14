import { clearSession, getUser, getToken } from './api.js';

export const money = (value) =>
  new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 0 })
    .format(Number(value || 0));

export function initials(name) {
  return String(name || '')
    .split(' ')
    .filter(Boolean)
    .slice(0, 2)
    .map((part) => part[0].toUpperCase())
    .join('');
}

export const fmtDate = (value) => (value ? String(value).slice(0, 10) : '—');

export const esc = (value) =>
  String(value ?? '').replace(/[&<>"']/g, (c) => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  }[c]));

export const badge = (status) =>
  `<span class="badge ${String(status ?? '').toLowerCase().replace(/\s+/g, '-')}">${esc(status ?? '—')}</span>`;

export function homeFor(role) {
  if (role === 'caretaker') return '/staff.html';
  if (role === 'owner') return '/admin/';
  if (role === 'admin') return '/admin/panel.html';
  return '/home.html';
}

/** Stops the page when there is no login, or the login belongs to another app. */
export function requireLogin(role) {
  const token = getToken();
  const user = getUser();
  if (!token || !user) {
    location.replace('/');
    return null;
  }
  if (role && user.role !== role) {
    location.replace(homeFor(user.role));
    return null;
  }
  return user;
}

export function logout() {
  clearSession();
  location.replace('/');
}

export function fill(id, value) {
  const node = document.getElementById(id);
  if (node) node.textContent = value;
}

export function toast(message, bad = false) {
  const node = document.createElement('div');
  node.className = `toast${bad ? ' bad' : ''}`;
  node.textContent = message;
  document.body.appendChild(node);
  setTimeout(() => node.remove(), 3200);
}

export function markTab(active) {
  for (const link of document.querySelectorAll('.tabbar a')) {
    link.classList.toggle('on', link.dataset.tab === active);
  }
}

/** Center popup dialog (Repairs / Notices detail). Close by button,
    backdrop tap, or Escape. */
export function showCenterPopup(html) {
  document.getElementById('popup-overlay')?.remove();
  const overlay = document.createElement('div');
  overlay.id = 'popup-overlay';
  overlay.style.cssText =
    'position:fixed;inset:0;background:rgba(10,18,36,.55);display:flex;align-items:center;justify-content:center;padding:18px;z-index:9999';
  overlay.innerHTML = `<div role="dialog" aria-modal="true" style="background:#fff;border-radius:20px;max-width:430px;width:100%;max-height:85vh;overflow:auto;padding:22px 20px 18px;box-shadow:0 18px 50px rgba(10,18,36,.35)">${html}</div>`;
  overlay.addEventListener('click', (event) => {
    if (event.target === overlay) overlay.remove();
  });
  overlay.querySelector('[data-popup-close]')?.addEventListener('click', () => overlay.remove());
  document.body.appendChild(overlay);
  const onKey = (event) => {
    if (event.key === 'Escape') {
      overlay.remove();
      document.removeEventListener('keydown', onKey);
    }
  };
  document.addEventListener('keydown', onKey);
  overlay.querySelector('[data-popup-close]')?.focus();
}

/** Bell with unread badge in the page header; opens the notification
    shade (center popup). navigateByType maps a notification type to a
    URL. Returns a refresh function for the badge. */
export function initNotificationBell(customMap = null) {
  const navigateByType = customMap ?? {
    rent_due: '/rent.html',
    rent_approved: '/rent.html',
    rent_rejected: '/rent.html',
    complaint_status: '/complaints.html',
    notice_created: '/notices.html',
    leaving_status: '/profile.html',
    vacant_flat: '/home.html',
  };
  const row = document.querySelector('.top-row');
  const avatar = row?.querySelector('.avatar');
  if (!row || !avatar || document.getElementById('notif-bell')) {
    return () => {};
  }

  const button = document.createElement('button');
  button.id = 'notif-bell';
  button.type = 'button';
  button.title = 'Notifications';
  button.style.cssText =
    'background:none;border:none;font-size:21px;line-height:1;padding:6px;position:relative;color:#fff;cursor:pointer';
  button.innerHTML = `🔔<span id="notif-badge" hidden style="position:absolute;top:0;right:0;background:#D97706;color:#fff;font-size:10px;font-weight:800;border-radius:999px;padding:1px 6px"></span>`;
  row.insertBefore(button, avatar);

  const badge = button.querySelector('#notif-badge');
  async function refresh() {
    try {
      const { getNotifications } = await import('./api.js');
      const data = await getNotifications();
      const count = data.unreadCount ?? 0;
      badge.textContent = String(count);
      badge.hidden = count === 0;
    } catch {
      badge.hidden = true;
    }
  }

  button.addEventListener('click', async () => {
    const { getNotifications, markAllNotificationsRead, markNotificationRead } =
      await import('./api.js');
    let items = [];
    try {
      items = (await getNotifications()).notifications ?? [];
    } catch {
      items = [];
    }
    const listHtml = items.length
      ? items
          .map(
            (row) => `<div data-notif="${esc(row.id ?? '')}" data-type="${esc(row.type)}" style="padding:11px 2px;border-bottom:1px solid #eef1f6;cursor:pointer">
              <strong style="font-size:14px">${row.isRead ? '' : '● '}${esc(row.title)}</strong>
              <p style="margin-top:3px;line-height:1.45">${esc(row.body ?? '')}</p>
              <p class="meta" style="margin-top:3px">${esc(fmtDate(row.createdAt))}</p>
            </div>`,
          )
          .join('')
      : '<p class="empty">No notifications yet.</p>';
    showCenterPopup(`
      <div class="r1">
        <strong style="font-size:17px">Notifications</strong>
        <button type="button" id="notif-read-all" style="background:none;border:none;color:#2B4A86;font-weight:700;cursor:pointer">Mark all read</button>
      </div>
      <div style="margin-top:10px;max-height:55vh;overflow:auto">${listHtml}</div>
      <button class="btn" data-popup-close style="width:100%;margin-top:14px">Close</button>
    `);

    const overlay = document.getElementById('popup-overlay');
    overlay?.querySelector('#notif-read-all')?.addEventListener('click', async () => {
      try {
        await markAllNotificationsRead();
      } catch {
        /* the badge refresh below still runs */
      }
      overlay.remove();
      refresh();
    });
    for (const node of overlay?.querySelectorAll('[data-notif]') ?? []) {
      node.addEventListener('click', async () => {
        const id = node.dataset.notif;
        if (id) {
          try {
            await markNotificationRead(id);
          } catch {
            /* navigation matters more */
          }
        }
        overlay.remove();
        refresh();
        const url = navigateByType[node.dataset.type];
        if (url) location.href = url;
      });
    }
  });

  refresh();
  return refresh;
}

/** Shared header for inner pages. */
export function paintHeader(name, subtitle) {
  fill('who', name);
  fill('avatar', initials(name));
  fill('subtitle', subtitle);
}
