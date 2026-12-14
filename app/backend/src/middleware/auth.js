import { config } from '../config.js';
import { verifyToken } from '../utils/jwt.js';
import { forbidden, unauthorized } from '../http/respond.js';
import { findById } from '../models/user.model.js';

/** Adds req.user, or throws 401/403. Pass allowed roles to lock a screen. */
export function requireAuth(allowedRoles = []) {
  return function guard(req) {
    const header = String(req.headers.authorization || '');
    const token = header.startsWith('Bearer ') ? header.slice(7).trim() : '';
    const payload = verifyToken(token, config.jwtSecret);
    if (!payload) throw unauthorized('Session expired. Please log in again.');

    const user = findById(payload.sub);
    if (!user) throw unauthorized('Login not found');
    if (!user.is_active) throw unauthorized('This login is blocked');
    if (allowedRoles.length > 0 && !allowedRoles.includes(user.role)) {
      throw forbidden('This login cannot open this screen');
    }
    req.user = user;
  };
}
