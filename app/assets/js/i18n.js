const STRINGS = {
  en: {
    heroSub: 'One app for rent, flats, staff and repairs',
    roleTag: 'Flat member login',
    emailLabel: 'Email / Username',
    passwordLabel: 'Password',
    remember: 'Remember me',
    forgot: 'Forgot password?',
    login: 'Login',
    loggingIn: 'Checking…',
    hint: 'No login yet? Ask your building owner to add you.',
    foot: 'Secure login · Developed by Microkernel IT Services',
    forgotMessage: 'Ask the building owner to reset your password. Your email is your username.',
    showPassword: 'Show password',
    hidePassword: 'Hide password',
    emailRequired: 'Email is required',
    emailInvalid: 'Enter a valid email',
    passwordRequired: 'Password is required',
    offline: 'Cannot reach the server. Check your connection.',
  },
  mr: {
    heroSub: 'भाडे, फ्लॅट, कर्मचारी आणि दुरुस्तीसाठी एकच ॲप',
    roleTag: 'फ्लॅट सदस्य लॉगिन',
    emailLabel: 'ईमेल / वापरकर्तानाव',
    passwordLabel: 'पासवर्ड',
    remember: 'मला लक्षात ठेवा',
    forgot: 'पासवर्ड विसरलात?',
    login: 'लॉगिन',
    loggingIn: 'तपासत आहे…',
    hint: 'लॉगिन नाही? इमारतीच्या मालकाला सांगा.',
    foot: 'सुरक्षित लॉगिन · Microkernel IT Services',
    forgotMessage: 'पासवर्ड बदलण्यासाठी इमारतीच्या मालकाला सांगा. तुमचा ईमेल हेच वापरकर्तानाव आहे.',
    showPassword: 'पासवर्ड दाखवा',
    hidePassword: 'पासवर्ड लपवा',
    emailRequired: 'ईमेल आवश्यक आहे',
    emailInvalid: 'योग्य ईमेल टाका',
    passwordRequired: 'पासवर्ड आवश्यक आहे',
    offline: 'सर्व्हरशी संपर्क होत नाही. कनेक्शन तपासा.',
  },
};

const LANG_KEY = 'sadguru.lang';

export function getLang() {
  return localStorage.getItem(LANG_KEY) === 'mr' ? 'mr' : 'en';
}

export function setLang(lang) {
  localStorage.setItem(LANG_KEY, lang === 'mr' ? 'mr' : 'en');
}

export function t(key) {
  const lang = getLang();
  return STRINGS[lang][key] ?? STRINGS.en[key] ?? key;
}

/** Fills every element that has data-i18n. */
export function applyLanguage() {
  document.documentElement.lang = getLang() === 'mr' ? 'mr' : 'en';
  for (const node of document.querySelectorAll('[data-i18n]')) {
    node.textContent = t(node.dataset.i18n);
  }
  for (const button of document.querySelectorAll('[data-lang]')) {
    button.classList.toggle('is-on', button.dataset.lang === getLang());
  }
}
