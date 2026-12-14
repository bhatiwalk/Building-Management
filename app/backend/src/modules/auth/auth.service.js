import { config } from '../../config.js';
import { signToken } from '../../utils/jwt.js';
import { hashPassword, verifyPassword } from '../../utils/password.js';
import { newId } from '../../utils/id.js';
import { emailTaken, findByEmail, insertUser } from '../../models/user.model.js';
import { findByNumber } from '../../models/flat.model.js';
import { unauthorized } from '../../http/respond.js';
import { Checker, PHONE_PATTERN } from '../../utils/validate.js';
import { personDto } from '../shared/people.js';

const ROLE_LABEL = {
  admin: 'building admin',
  tenant: 'flat member',
  caretaker: 'caretaker',
  owner: 'building owner',
};

/** Never send the password hash to the app. */
export const toPublicUser = personDto;

export function login(email, password, expectedRole = null) {
  const user = findByEmail(email);

  if (!user || !verifyPassword(password, user.password_hash)) {
    throw unauthorized('Wrong email or password');
  }
  if (user.status === 'Pending') {
    throw unauthorized('Your request is still waiting for approval.');
  }
  if (!user.is_active || user.status === 'Blocked') {
    throw unauthorized('This login is blocked. Please contact the building owner.');
  }
  if (expectedRole && user.role !== expectedRole) {
    throw unauthorized(`This login belongs to a ${ROLE_LABEL[user.role] || user.role}. Use the right app.`);
  }

  const token = signToken(
    { sub: user.id, role: user.role },
    config.jwtSecret,
    config.tokenTtlSeconds,
  );

  return {
    token,
    tokenType: 'Bearer',
    expiresIn: config.tokenTtlSeconds,
    user: toPublicUser(user),
  };
}

/** Self registration. A flat member sends a request; the admin approves it. */
export function registerAccount(body) {
  const fullName = String(body.fullName ?? '').trim();
  const email = String(body.email ?? '').trim();
  const phone = String(body.phone ?? '').trim();
  const password = String(body.password ?? '');
  const flatNumber = String(body.flatNumber ?? '').trim();

  const check = new Checker();
  check.required('fullName', fullName, 'Write your full name');
  check.min('fullName', fullName, 3, 'Write your full name');
  check.email('email', email);
  check.required('phone', phone, 'Phone number is required');
  check.phone('phone', phone);
  check.password('password', password);
  check.required('flatNumber', flatNumber, 'Choose your flat');

  if (email && emailTaken(email)) {
    check.fields.email = 'This email already has a login';
  }
  if (flatNumber && !findByNumber(flatNumber)) {
    check.fields.flatNumber = 'Choose a flat from the list';
  }
  check.throwIfAny('Please check the highlighted fields');

  const id = newId();
  insertUser({
    id,
    fullName,
    email,
    phone,
    role: 'tenant',
    flatNumber,
    address: String(body.address ?? '').trim() || null,
    emergencyContact: String(body.emergencyContact ?? '').trim() || null,
    members: String(body.members ?? '').trim() || null,
    status: 'Pending',
    passwordHash: hashPassword(password),
  });

  const user = findByEmail(email);
  return {
    message: 'Your request is sent. The building owner will approve it soon.',
    user: toPublicUser(user),
  };
}

/** Only used by the seed and the admin panel. */
export const PHONE_OK = PHONE_PATTERN;
