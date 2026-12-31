import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { issueToken } from '../auth/tokens.js';
import { conflict, unauthorized } from '../errors.js';
import { publicUser, randomPlayerName } from './users.js';

const registerBody = z.object({
  email: z.email().transform((e) => e.toLowerCase()),
  password: z.string().min(8).max(200),
  name: z.string().trim().max(40).default(''),
});
const loginBody = z.object({ email: z.string().transform((e) => e.trim().toLowerCase()), password: z.string() });
// `name` is accepted from older app builds but ignored: names start made-up.
const appleBody = z.object({
  identityToken: z.string().min(1),
  authorizationCode: z.string().min(1).max(2000).optional(),
  name: z.string().optional(),
});
const googleBody = z.object({ idToken: z.string().min(1) });

const session = (user) => ({ token: issueToken(user), user: publicUser(user) });

// Finds the user by provider ID, then by the provider's verified email,
// otherwise creates a new user with a made-up public name.
//
// Emails typed at registration are not verified, so a verified provider
// email outranks them: linking removes the account's password and signs
// out its other devices. Otherwise someone could register another
// person's email first and keep using the account after they link it.
const signInWithProvider = async (pool, column, { sub, email }, rng) => {
  const bySub = await pool.query(`SELECT * FROM users WHERE ${column} = $1`, [sub]);
  if (bySub.rows[0]) return bySub.rows[0];
  if (email) {
    const linked = await pool.query(
      `UPDATE users SET ${column} = $1, password_hash = NULL,
         token_version = token_version + CASE WHEN password_hash IS NULL THEN 0 ELSE 1 END
       WHERE email = $2 AND ${column} IS NULL RETURNING *`,
      [sub, email]
    );
    if (linked.rows[0]) return linked.rows[0];
  }
  const created = await pool.query(
    `INSERT INTO users (email, name, ${column}) VALUES ($1, $2, $3)
     ON CONFLICT (email) DO NOTHING RETURNING *`,
    [email, randomPlayerName(rng), sub]
  );
  if (created.rows[0]) return created.rows[0];
  // The email already belongs to an account tied to another ID of this provider.
  return (
    await pool.query(`INSERT INTO users (email, name, ${column}) VALUES (NULL, $1, $2) RETURNING *`, [randomPlayerName(rng), sub])
  ).rows[0];
};

export const authRoutes = ({ pool, rng, verifyApple, verifyGoogle, appleTokens }) => {
  const r = Router();

  r.post('/register', async (req, res) => {
    const { email, password, name } = registerBody.parse(req.body);
    const hash = await bcrypt.hash(password, 10);
    const result = await pool.query(
      'INSERT INTO users (email, password_hash, name) VALUES ($1, $2, $3) ON CONFLICT (email) DO NOTHING RETURNING *',
      [email, hash, name || randomPlayerName(rng)]
    );
    if (!result.rows[0]) throw conflict('An account with this email already exists', 'email_taken');
    res.status(201).json(session(result.rows[0]));
  });

  r.post('/login', async (req, res) => {
    const { email, password } = loginBody.parse(req.body);
    const user = (await pool.query('SELECT * FROM users WHERE email = $1', [email])).rows[0];
    const ok = user?.password_hash && (await bcrypt.compare(password, user.password_hash));
    if (!ok) throw unauthorized('Wrong email or password', 'bad_credentials');
    res.json(session(user));
  });

  r.post('/apple', async (req, res) => {
    const { identityToken, authorizationCode } = appleBody.parse(req.body);
    const claims = await verifyApple(identityToken);
    let user = await signInWithProvider(pool, 'apple_sub', claims, rng);
    if (authorizationCode && appleTokens) {
      // Kept so that deleting the account can revoke Sign in with Apple.
      try {
        const refresh = await appleTokens.exchangeCode(authorizationCode, claims.clientId);
        if (refresh) {
          user = (
            await pool.query('UPDATE users SET apple_refresh_token = $1, apple_client_id = $2 WHERE id = $3 RETURNING *', [
              refresh,
              claims.clientId,
              user.id,
            ])
          ).rows[0];
        }
      } catch (e) {
        console.error('Apple code exchange failed:', e.message);
      }
    }
    res.json(session(user));
  });

  r.post('/google', async (req, res) => {
    const { idToken } = googleBody.parse(req.body);
    const claims = await verifyGoogle(idToken);
    res.json(session(await signInWithProvider(pool, 'google_sub', claims, rng)));
  });

  return r;
};
