import { ApiError, getToken, login, setSession } from './api.js';
import { homeFor } from './ui.js';
import { applyLanguage, setLang, t } from './i18n.js';

const REMEMBER_KEY = 'sadguru.rememberEmail';

const form = document.getElementById('login-form');
const emailInput = document.getElementById('email');
const passwordInput = document.getElementById('password');
const emailField = document.getElementById('email-field');
const passwordField = document.getElementById('password-field');
const emailError = document.getElementById('email-error');
const passwordError = document.getElementById('password-error');
const formError = document.getElementById('form-error');
const submit = document.getElementById('submit');
const submitLabel = submit.querySelector('.btn-label');
const spinner = submit.querySelector('.spinner');
const remember = document.getElementById('remember');
const togglePassword = document.getElementById('toggle-password');

// Already signed in? Go straight to the right app.
if (getToken()) {
  const cached = JSON.parse(localStorage.getItem('sadguru.user') || 'null');
  if (cached?.role) location.replace(homeFor(cached.role));
}

// ---------- language ----------
applyLanguage();

for (const button of document.querySelectorAll('[data-lang]')) {
  button.addEventListener('click', () => {
    setLang(button.dataset.lang);
    applyLanguage();
    clearErrors();
  });
}

// ---------- remembered email ----------
const savedEmail = localStorage.getItem(REMEMBER_KEY);
if (savedEmail) {
  emailInput.value = savedEmail;
  remember.checked = true;
  passwordInput.focus();
}

// ---------- show / hide password ----------
togglePassword.addEventListener('click', () => {
  const show = passwordInput.type === 'password';
  passwordInput.type = show ? 'text' : 'password';
  togglePassword.setAttribute('aria-label', show ? t('hidePassword') : t('showPassword'));
});

// ---------- forgot password ----------
document.getElementById('forgot').addEventListener('click', () => {
  showFormError(t('forgotMessage'));
});

// ---------- helpers ----------
function clearErrors() {
  emailError.textContent = '';
  passwordError.textContent = '';
  emailField.classList.remove('has-error');
  passwordField.classList.remove('has-error');
  formError.hidden = true;
  formError.textContent = '';
}

function showFormError(message) {
  formError.textContent = message;
  formError.hidden = false;
}

function setBusy(busy) {
  submit.disabled = busy;
  spinner.hidden = !busy;
  submitLabel.textContent = busy ? t('loggingIn') : t('login');
}

function validate() {
  clearErrors();
  let ok = true;

  const email = emailInput.value.trim();
  if (!email) {
    emailError.textContent = t('emailRequired');
    emailField.classList.add('has-error');
    ok = false;
  } else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    emailError.textContent = t('emailInvalid');
    emailField.classList.add('has-error');
    ok = false;
  }

  if (!passwordInput.value) {
    passwordError.textContent = t('passwordRequired');
    passwordField.classList.add('has-error');
    ok = false;
  }
  return ok;
}

// ---------- submit ----------
form.addEventListener('submit', async (event) => {
  event.preventDefault();
  if (!validate()) return;

  const email = emailInput.value.trim();
  const password = passwordInput.value;

  setBusy(true);
  try {
    const session = await login(email, password);
    setSession(session);

    if (remember.checked) localStorage.setItem(REMEMBER_KEY, email);
    else localStorage.removeItem(REMEMBER_KEY);

    // The server tells us the role, so each person lands in the right app.
    location.replace(homeFor(session.user.role));
  } catch (error) {
    if (error instanceof ApiError) {
      const fields = error.details?.fields ?? {};
      if (fields.email) {
        emailError.textContent = fields.email;
        emailField.classList.add('has-error');
      }
      if (fields.password) {
        passwordError.textContent = fields.password;
        passwordField.classList.add('has-error');
      }
      if (!fields.email && !fields.password) {
        showFormError(error.status === 0 ? t('offline') : error.message);
      }
    } else {
      showFormError(t('offline'));
    }
    setBusy(false);
  }
});

// Clear the field error as soon as the user types.
emailInput.addEventListener('input', () => {
  emailField.classList.remove('has-error');
  emailError.textContent = '';
});
passwordInput.addEventListener('input', () => {
  passwordField.classList.remove('has-error');
  passwordError.textContent = '';
});
