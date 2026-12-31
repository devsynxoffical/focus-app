import pg from 'pg';
import request from 'supertest';
import { config } from '../src/config.js';
import { migrate } from '../src/db.js';
import { createApp } from '../src/app.js';
import { unauthorized } from '../src/errors.js';

config.jwtSecret = 'test-secret-test-secret-test-secret-123';
config.appleBundleIds = ['com.example.focus'];
config.googleClientIds = ['web-client'];

const url = process.env.TEST_DATABASE_URL || 'postgres://focus:focus@localhost:5432/focus_test';

export const setup = async () => {
  const pool = new pg.Pool({ connectionString: url });
  await pool.query('DROP SCHEMA public CASCADE; CREATE SCHEMA public;');
  await migrate(pool);
  const clock = { t: new Date('2026-06-01T10:00:00Z') };
  let rolls = [];
  const appleCalls = [];
  const appleTokens = {
    exchangeCode: async (code, clientId) => { appleCalls.push(['exchange', code, clientId]); return `refresh-${code}`; },
    revoke: async (token, clientId) => { appleCalls.push(['revoke', token, clientId]); return true; },
  };
  const app = createApp({
    pool,
    now: () => new Date(clock.t),
    rng: () => (rolls.length ? rolls.shift() : 0.99),
    authRateLimit: 1000,
    appleTokens,
    verifiers: {
      verifyApple: async (t) => {
        if (!t.startsWith('apple:')) throw unauthorized('Invalid Apple sign-in', 'invalid_apple_token');
        const [, sub, email] = t.split(':');
        return { sub, email: email || null, clientId: 'com.example.focus' };
      },
      verifyGoogle: async (t) => {
        if (!t.startsWith('google:')) throw unauthorized('Invalid Google sign-in', 'invalid_google_token');
        const [, sub, email] = t.split(':');
        return { sub, email, name: 'G User' };
      },
    },
  });
  const api = request(app);
  const advance = (minutes) => { clock.t = new Date(clock.t.getTime() + minutes * 60000); };
  const setRolls = (r) => { rolls = [...r]; };
  const signUp = async (email = `u${Math.random().toString(36).slice(2)}@ex.com`, name = '') => {
    const res = await api.post('/v1/auth/register').send({ email, password: 'password123', name });
    return { token: res.body.token, user: res.body.user, auth: { Authorization: `Bearer ${res.body.token}` } };
  };
  return { pool, api, advance, setRolls, signUp, clock, appleCalls };
};
