import jwt from 'jsonwebtoken';
import { config } from '../config.js';
import { unauthorized } from '../errors.js';

/** Signs a session token. `v` must match the user's token_version. */
export const issueToken = (user) =>
  jwt.sign({ sub: user.id, v: user.token_version ?? 0 }, config.jwtSecret, {
    expiresIn: config.jwtExpiresIn,
    algorithm: 'HS256',
  });

/** Checks the bearer token and that it has not been revoked. */
export const requireAuth = (pool) => async (req, _res, next) => {
  const header = req.get('authorization') || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) return next(unauthorized());
  let claims;
  try {
    claims = jwt.verify(token, config.jwtSecret, { algorithms: ['HS256'] });
  } catch {
    return next(unauthorized('Session expired, please sign in again', 'invalid_token'));
  }
  try {
    const row = (await pool.query('SELECT token_version FROM users WHERE id = $1', [claims.sub])).rows[0];
    if (!row || row.token_version !== (claims.v ?? 0)) {
      return next(unauthorized('Session expired, please sign in again', 'invalid_token'));
    }
    req.userId = claims.sub;
    next();
  } catch (e) {
    next(e);
  }
};
