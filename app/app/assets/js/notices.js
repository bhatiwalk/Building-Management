import { ApiError, clearSession, getNotices } from './api.js';
import { esc, fill, fmtDate, initials, initNotificationBell, markTab, requireLogin, showCenterPopup } from './ui.js';

const user = requireLogin();
initNotificationBell();
if (user) {
  fill('who', user.fullName);
  fill('avatar', initials(user.fullName));
}
markTab('notices');

const list = document.getElementById('list');

async function load() {
  try {
    const data = await getNotices();
    list.innerHTML = data.notices.length
      ? data.notices.map((row, index) => `
          <div class="item" data-idx="${index}" style="cursor:pointer">
            <div class="r1">
              <strong>${esc(row.title)}</strong>
              ${row.isPinned ? '<span class="badge pending">Pinned</span>' : ''}
            </div>
            <p>${esc(row.content)}</p>
            <p class="meta">${esc(fmtDate(row.date))}</p>
          </div>`).join('')
      : '<p class="empty">No notices yet.</p>';

    for (const item of list.querySelectorAll('.item[data-idx]')) {
      item.addEventListener('click', () => {
        const row = data.notices[Number(item.dataset.idx)];
        if (!row) return;
        showCenterPopup(`
          <div class="r1">
            <strong style="font-size:17px">${esc(row.title)}</strong>
            ${row.isPinned ? '<span class="badge pending">Pinned</span>' : ''}
          </div>
          <p class="meta" style="margin-top:8px">${esc(fmtDate(row.date))}</p>
          <p style="margin-top:12px;line-height:1.55">${esc(row.content)}</p>
          <button class="btn" data-popup-close style="width:100%;margin-top:18px">Close</button>
        `);
      });
    }
  } catch (error) {
    if (error instanceof ApiError && error.status === 401) {
      clearSession();
      location.replace('/');
      return;
    }
    list.innerHTML = `<p class="empty">${esc(error.message)}</p>`;
  }
}

load();
