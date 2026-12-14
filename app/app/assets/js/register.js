import { ApiError, getBuildingFlats, registerMember } from './api.js';

const form = document.getElementById('register-form');
const flatSelect = document.getElementById('flatNumber');
const submit = document.getElementById('submit');
const formError = document.getElementById('form-error');
const done = document.getElementById('done');

const FIELDS = ['fullName', 'email', 'phone', 'flatNumber', 'members', 'emergencyContact', 'password', 'confirm'];

/* ---------------------------- flats ---------------------------- */

async function loadFlats() {
  try {
    const data = await getBuildingFlats();
    if (!data.flats.length) {
      flatSelect.innerHTML = '<option value="">No flats found</option>';
      return;
    }
    flatSelect.innerHTML = ['<option value="">Choose your flat</option>']
      .concat(data.flats.map((flat) => {
        const state = flat.status === 'Active' ? 'occupied' : flat.status.toLowerCase();
        return `<option value="${flat.flatNumber}">Flat ${flat.flatNumber} · ${flat.flatType} · ${state}</option>`;
      }))
      .join('');
  } catch {
    flatSelect.innerHTML = '<option value="">Cannot load flats</option>';
  }
}

loadFlats();

/* --------------------------- helpers --------------------------- */

function clearErrors() {
  formError.hidden = true;
  for (const key of FIELDS) {
    const node = document.getElementById(`${key}-error`);
    if (node) node.textContent = '';
    const field = document.getElementById(`${key}-field`);
    if (field) field.classList.remove('has-error');
  }
}

function fail(key, message) {
  const node = document.getElementById(`${key}-error`);
  if (node) node.textContent = message;
  const field = document.getElementById(`${key}-field`);
  if (field) field.classList.add('has-error');
}

function setBusy(busy) {
  submit.disabled = busy;
  submit.querySelector('.btn-label').textContent = busy ? 'Sending…' : 'Create account';
  submit.querySelector('.spinner').hidden = !busy;
}

function validate() {
  clearErrors();
  let ok = true;

  const value = (key) => document.getElementById(key).value.trim();

  if (!value('fullName')) { fail('fullName', 'Write your full name'); ok = false; }
  if (!value('email')) { fail('email', 'Email is required'); ok = false; }
  else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value('email'))) { fail('email', 'Enter a valid email'); ok = false; }
  if (!value('phone')) { fail('phone', 'Phone number is required'); ok = false; }
  else if (!/^[0-9+\-\s()]{7,15}$/.test(value('phone'))) { fail('phone', 'Enter a valid phone number'); ok = false; }
  if (!value('flatNumber')) { fail('flatNumber', 'Choose your flat'); ok = false; }
  if (!value('password')) { fail('password', 'Password is required'); ok = false; }
  else if (value('password').length < 8) { fail('password', 'Use at least 8 characters'); ok = false; }
  if (value('confirm') !== value('password')) { fail('confirm', 'Passwords do not match'); ok = false; }

  return ok;
}

/* ---------------------------- submit ---------------------------- */

form.addEventListener('submit', async (event) => {
  event.preventDefault();
  if (!validate()) return;

  setBusy(true);
  try {
    const result = await registerMember({
      fullName: document.getElementById('fullName').value.trim(),
      email: document.getElementById('email').value.trim(),
      phone: document.getElementById('phone').value.trim(),
      flatNumber: document.getElementById('flatNumber').value,
      members: document.getElementById('members').value.trim(),
      emergencyContact: document.getElementById('emergencyContact').value.trim(),
      password: document.getElementById('password').value,
    });

    form.hidden = true;
    done.hidden = false;
    document.getElementById('done-text').textContent = result.message
      ?? 'Your account is waiting for approval.';
  } catch (error) {
    const fields = error instanceof ApiError ? error.details?.fields ?? {} : {};
    if (Object.keys(fields).length) {
      for (const [key, message] of Object.entries(fields)) fail(key, message);
    } else {
      formError.textContent = error instanceof ApiError && error.status === 0
        ? 'Cannot reach the server. Check your connection.'
        : error.message || 'Could not create the account';
      formError.hidden = false;
    }
  } finally {
    setBusy(false);
  }
});

for (const key of FIELDS) {
  const input = document.getElementById(key);
  if (input) {
    input.addEventListener('input', () => {
      const field = document.getElementById(`${key}-field`);
      if (field) field.classList.remove('has-error');
      const node = document.getElementById(`${key}-error`);
      if (node) node.textContent = '';
    });
  }
}
