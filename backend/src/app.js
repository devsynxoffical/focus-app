import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import { rateLimit } from 'express-rate-limit';
import { ZodError } from 'zod';
import { config } from './config.js';
import { HttpError } from './errors.js';
import { requireAuth } from './auth/tokens.js';
import { appleTokens as realAppleTokens, verifyApple, verifyGoogle } from './auth/social.js';
import { legalRoutes } from './routes/legal.js';
import { authRoutes } from './routes/auth.js';
import { meRoutes } from './routes/me.js';
import { focusRoutes } from './routes/focus.js';
import { realmRoutes } from './routes/realm.js';
import { chestRoutes } from './routes/chests.js';
import { leaderboardRoutes } from './routes/leaderboard.js';

/**
 * Builds the Express app. Tests pass their own clock, random source and
 * sign-in verifiers.
 */
export const createApp = ({
  pool,
  now = () => new Date(),
  rng = Math.random,
  verifiers = { verifyApple, verifyGoogle },
  appleTokens = realAppleTokens,
  authRateLimit = 30,
}) => {
  const app = express();
  app.set('trust proxy', 1);
  app.use(helmet());
  app.use(cors(config.corsOrigins.length ? { origin: config.corsOrigins } : {}));
  app.use(express.json({ limit: '50kb' }));

  app.get('/health', async (_req, res) => {
    await pool.query('SELECT 1');
    res.json({ ok: true });
  });

  const deps = { pool, now, rng, appleTokens, ...verifiers };
  const auth = requireAuth(pool);
  app.use(legalRoutes());
  app.use('/v1/auth', rateLimit({ windowMs: 15 * 60 * 1000, limit: authRateLimit }), authRoutes(deps));
  app.use('/v1/me', auth, meRoutes(deps));
  app.use('/v1/focus', auth, focusRoutes(deps));
  app.use('/v1/realm', auth, realmRoutes(deps));
  app.use('/v1/chests', auth, chestRoutes(deps));
  app.use('/v1/leaderboard', auth, leaderboardRoutes(deps));

  app.use((_req, res) => res.status(404).json({ error: { code: 'not_found', message: 'Not found' } }));

  // eslint-disable-next-line no-unused-vars
  app.use((err, _req, res, _next) => {
    if (err instanceof ZodError) {
      const message = err.issues.map((i) => `${i.path.join('.') || 'input'}: ${i.message}`).join('; ');
      return res.status(400).json({ error: { code: 'invalid_input', message } });
    }
    if (err instanceof HttpError) {
      return res.status(err.status).json({ error: { code: err.code, message: err.message } });
    }
    if (err.type === 'entity.parse.failed') {
      return res.status(400).json({ error: { code: 'invalid_json', message: 'Invalid JSON body' } });
    }
    console.error(err);
    res.status(500).json({ error: { code: 'server_error', message: 'Something went wrong' } });
  });

  return app;
};
