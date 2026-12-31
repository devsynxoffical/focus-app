import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { issueToken } from '../auth/tokens.js';
import { conflict, unauthorized } from '../errors.js';
import { publicUser } from './users.js';

const registerBody = z.object({
  email: z.email().transform((e) => e.toLowerCase()),
  password: z.string().min(8).max(200),
  name: z.string().trim().max(40).default(''),
});
const loginBody = z.object({ email: z.string().transform((e) => e.trim().toLowerCase()), password: z.string() });
const appleBody = z.object({ identityToken: z.string().min(1), name: z.string().trim().max(40).optional() });
const googleBody = z.object({ idToken: z.string().min(1) });

const session = (user) => ({ token: issueToken(user.id), user: publicUser(user) });

// Finds the user by provider ID, then by verified email (linking the
// provider to that account), otherwise creates a new user.
const signInWithProvider = async (pool, column, { sub, email, name }) => {
  const bySub = await pool.query(`SELECT * FROM users WHERE ${column} = $1`, [sub]);
  if (bySub.rows[0]) return bySub.rows[0];
  if (email) {
    const linked = await pool.query(`UPDATE users SET ${column} = $1 WHERE email = $2 RETURNING *`, [sub, email]);
    if (linked.rows[0]) return linked.rows[0];
  }
  const created = await pool.query(
    `INSERT INTO users (email, name, ${column}) VALUES ($1, $2, $3) RETURNING *`,
    [email, name || '', sub]
  );
  return created.rows[0];
};

export const authRoutes = ({ pool, verifyApple, verifyGoogle }) => {
  const r = Router();

  r.post('/register', async (req, res) => {
    const { email, password, name } = registerBody.parse(req.body);
    const hash = await bcrypt.hash(password, 10);
    const result = await pool.query(
      'INSERT INTO users (email, password_hash, name) VALUES ($1, $2, $3) ON CONFLICT (email) DO NOTHING RETURNING *',
      [email, hash, name]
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
    const { identityToken, name } = appleBody.parse(req.body);
    const claims = await verifyApple(identityToken);
    res.json(session(await signInWithProvider(pool, 'apple_sub', { ...claims, name })));
  });

  r.post('/google', async (req, res) => {
    const { idToken } = googleBody.parse(req.body);
    const claims = await verifyGoogle(idToken);
    res.json(session(await signInWithProvider(pool, 'google_sub', claims)));
  });

  return r;
};
