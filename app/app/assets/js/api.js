const TOKEN_KEY = 'sadguru.token';
const USER_KEY = 'sadguru.user';

export class ApiError extends Error {
  constructor(message, status, details) {
    super(message);
    this.status = status;
    this.details = details;
  }
}

export async function request(path, { method = 'GET', body, auth = true } = {}) {
  const headers = { accept: 'application/json' };
  if (body !== undefined) headers['content-type'] = 'application/json';

  const token = getToken();
  if (auth && token) headers.authorization = `Bearer ${token}`;

  let response;
  try {
    response = await fetch(path, {
      method,
      headers,
      body: body === undefined ? undefined : JSON.stringify(body),
    });
  } catch {
    throw new ApiError('Cannot reach the server. Check your connection.', 0);
  }

  const text = await response.text();
  const data = text ? JSON.parse(text) : {};

  if (!response.ok) {
    if (response.status === 401 && auth) clearSession();
    throw new ApiError(data.error || 'Request failed', response.status, data.details);
  }
  return data;
}

export const getToken = () => localStorage.getItem(TOKEN_KEY);

export function getUser() {
  try {
    return JSON.parse(localStorage.getItem(USER_KEY) || 'null');
  } catch {
    return null;
  }
}

export function setSession({ token, user }) {
  localStorage.setItem(TOKEN_KEY, token);
  localStorage.setItem(USER_KEY, JSON.stringify(user));
}

export function clearSession() {
  localStorage.removeItem(TOKEN_KEY);
  localStorage.removeItem(USER_KEY);
}

/* ---------- login and registration ---------- */

/** One login for every app. The answer tells us the role. */
export const login = (email, password) =>
  request('/api/auth/login', { method: 'POST', body: { email, password }, auth: false });

export const loginAs = (role, email, password) =>
  request(`/api/auth/${role}/login`, { method: 'POST', body: { email, password }, auth: false });

export const registerMember = (payload) =>
  request('/api/auth/register', { method: 'POST', body: payload, auth: false });

export const getBuildingFlats = () => request('/api/public/flats', { auth: false });

/* ---------- flat member ---------- */

export const getSummary = () => request('/api/tenant/summary');

export async function payRent(period, screenshotFile) {
  // The API reads the raw image bytes (not multipart form data), so the
  // content type must be the image type. This keeps the saved file and
  // its extension correct.
  const byExtension = {
    png: 'image/png', jpg: 'image/jpeg', jpeg: 'image/jpeg', webp: 'image/webp',
  };
  const ext = (screenshotFile.name || '').split('.').pop()?.toLowerCase();
  const headers = {
    accept: 'application/json',
    'content-type': screenshotFile.type || byExtension[ext] || 'image/png',
    'x-payment-method': 'UPI',
  };
  const token = getToken();
  if (token) headers.authorization = `Bearer ${token}`;

  let response;
  try {
    response = await fetch(`/api/tenant/rent/${encodeURIComponent(period)}/pay`, {
      method: 'POST',
      headers,
      body: screenshotFile,
    });
  } catch {
    throw new ApiError('Cannot reach the server. Check your connection.', 0);
  }

  const text = await response.text();
  const data = text ? JSON.parse(text) : {};
  if (!response.ok) {
    if (response.status === 401) clearSession();
    throw new ApiError(data.error || 'Request failed', response.status, data.details);
  }
  return data;
}
export const getRent = (year) => request(`/api/tenant/rent?year=${year}`);
export const getNotices = () => request('/api/tenant/notices');
export const getNotifications = () => request('/api/notifications');
export const markNotificationRead = (id) =>
  request(`/api/notifications/${id}/read`, { method: 'POST', body: {} });
export const markAllNotificationsRead = () =>
  request('/api/notifications/read-all', { method: 'POST', body: {} });
export const getComplaints = () => request('/api/tenant/complaints');
export const getProfile = () => request('/api/tenant/profile');
export const createComplaint = (payload) =>
  request('/api/tenant/complaints', { method: 'POST', body: payload });

/* ---------- caretaker ---------- */

export const getCaretakerSummary = () => request('/api/caretaker/summary');
export const getCaretakerProfile = () => request('/api/caretaker/profile');
export const getCaretakerComplaints = () => request('/api/caretaker/complaints');
export const setComplaintStatus = (id, status) =>
  request(`/api/caretaker/complaints/${id}`, { method: 'PUT', body: { status } });
export const getVisitors = () => request('/api/caretaker/visitors');
export const addVisitor = (payload) =>
  request('/api/caretaker/visitors', { method: 'POST', body: payload });
export const checkoutVisitor = (id) =>
  request(`/api/caretaker/visitors/${id}/checkout`, { method: 'PUT', body: {} });
export const getTankers = () => request('/api/caretaker/tankers');
export const addTanker = (payload) =>
  request('/api/caretaker/tankers', { method: 'POST', body: payload });
export const getMyLightBills = () => request('/api/caretaker/light-bills');
export const deleteMyLightBill = (id) =>
  request(`/api/caretaker/light-bills/${id}`, { method: 'DELETE' });

export async function uploadLightBill(screenshotFile, note = '') {
  const headers = {
    accept: 'application/json',
    'content-type': screenshotFile.type || 'image/png',
  };
  const token = getToken();
  if (token) headers.authorization = `Bearer ${token}`;

  let response;
  try {
    response = await fetch(`/api/caretaker/light-bill?note=${encodeURIComponent(note)}`, {
      method: 'POST',
      headers,
      body: screenshotFile,
    });
  } catch {
    throw new ApiError('Cannot reach the server. Check your connection.', 0);
  }

  const text = await response.text();
  const data = text ? JSON.parse(text) : {};
  if (!response.ok) {
    if (response.status === 401) clearSession();
    throw new ApiError(data.error || 'Request failed', response.status, data.details);
  }
  return data;
}

