import { badRequest } from '../http/respond.js';

export const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
export const PHONE_PATTERN = /^[0-9+\-\s()]{7,15}$/;

/** Collects field errors, then throws them all at once. */
export class Checker {
  constructor() {
    this.fields = {};
  }

  required(key, value, message = 'This field is required') {
    if (!String(value ?? '').trim()) this.fields[key] = message;
    return this;
  }

  email(key, value, message = 'Enter a valid email') {
    const text = String(value ?? '').trim();
    if (!text) this.fields[key] = 'Email is required';
    else if (!EMAIL_PATTERN.test(text)) this.fields[key] = message;
    return this;
  }

  phone(key, value) {
    const text = String(value ?? '').trim();
    if (text && !PHONE_PATTERN.test(text)) this.fields[key] = 'Enter a valid phone number';
    return this;
  }

  min(key, value, length, message = `Use at least ${length} characters`) {
    const text = String(value ?? '').trim();
    if (text && text.length < length) this.fields[key] = message;
    return this;
  }

  password(key, value, length = 8) {
    const text = String(value ?? '');
    if (!text) this.fields[key] = 'Password is required';
    else if (text.length < length) this.fields[key] = `Use at least ${length} characters`;
    return this;
  }

  oneOf(key, value, list, message = 'Choose a valid option') {
    if (!list.includes(String(value ?? ''))) this.fields[key] = message;
    return this;
  }

  int(key, value, message = 'Enter a whole number') {
    if (value === undefined || value === null || value === '') return this;
    if (!Number.isFinite(Number(value)) || Number(value) < 0) this.fields[key] = message;
    return this;
  }

  date(key, value, message = 'Use the date picker') {
    const text = String(value ?? '').trim();
    if (text && !/^\d{4}-\d{2}-\d{2}$/.test(text)) this.fields[key] = message;
    return this;
  }

  period(key, value, message = 'Use the month picker') {
    const text = String(value ?? '').trim();
    if (!/^\d{4}-\d{2}$/.test(text)) this.fields[key] = message;
    return this;
  }

  get ok() {
    return Object.keys(this.fields).length === 0;
  }

  throwIfAny(message = 'Please check the highlighted fields') {
    if (!this.ok) throw badRequest(message, { fields: this.fields });
  }
}

export const text = (value, fallback = null) => {
  const result = String(value ?? '').trim();
  return result === '' ? fallback : result;
};

export const number = (value, fallback = 0) => {
  const result = Number(value);
  return Number.isFinite(result) ? Math.trunc(result) : fallback;
};
