import { badRequest, readJson, sendJson } from '../../http/respond.js';
import { EMAIL_PATTERN } from '../../utils/validate.js';
import { login, registerAccount, toPublicUser } from './auth.service.js';

export async function loginHandler(req, res, expectedRole = null) {
  const body = await readJson(req);

  const email = String(body.email ?? '').trim();
  const password = String(body.password ?? '');

  const fields = {};
  if (!email) fields.email = 'Email is required';
  else if (!EMAIL_PATTERN.test(email)) fields.email = 'Enter a valid email';

  if (!password) fields.password = 'Password is required';

  if (Object.keys(fields).length > 0) {
    throw badRequest('Please check the highlighted fields', { fields });
  }

  const result = login(email, password, expectedRole);
  sendJson(res, 200, result);
}

export function meHandler(req, res) {
  sendJson(res, 200, { user: toPublicUser(req.user) });
}

export async function registerHandler(req, res) {
  const body = await readJson(req);
  sendJson(res, 201, registerAccount(body));
}
