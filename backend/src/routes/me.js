import { Router } from 'express';
import { z } from 'zod';
import { notFound } from '../errors.js';
import { realmLevel } from '../game/catalog.js';
import { getUser, publicUser } from './users.js';

const patchBody = z.object({ name: z.string().trim().max(40) });

const dayKey = (d) => d.toISOString().slice(0, 10);

// Consecutive UTC days with a completed session, ending today or yesterday.
export const streakDays = (dates, now) => {
  const days = new Set(dates.map((d) => dayKey(new Date(d))));
  const cursor = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
  if (!days.has(dayKey(cursor))) cursor.setUTCDate(cursor.getUTCDate() - 1);
  let streak = 0;
  while (days.has(dayKey(cursor))) {
    streak += 1;
    cursor.setUTCDate(cursor.getUTCDate() - 1);
  }
  return streak;
};

export const meRoutes = ({ pool, now, appleTokens }) => {
  const r = Router();

  r.get('/', async (req, res) => {
    const user = await getUser(pool, req.userId);
    if (!user) throw notFound('Account not found');
    const totals = await pool.query(
      `SELECT COALESCE(SUM(minutes), 0)::int AS minutes, COUNT(*)::int AS sessions
         FROM focus_sessions WHERE user_id = $1 AND status = 'completed'`,
      [req.userId]
    );
    const recent = await pool.query(
      `SELECT ended_at FROM focus_sessions
        WHERE user_id = $1 AND status = 'completed' AND ended_at > now() - interval '400 days'`,
      [req.userId]
    );
    const placements = (await pool.query('SELECT kind, level FROM placements WHERE user_id = $1', [req.userId])).rows;
    res.json({
      user: publicUser(user),
      stats: {
        totalMinutes: totals.rows[0].minutes,
        sessionsCompleted: totals.rows[0].sessions,
        streakDays: streakDays(recent.rows.map((x) => x.ended_at), now()),
        realmLevel: realmLevel(placements),
      },
    });
  });

  r.patch('/', async (req, res) => {
    const { name } = patchBody.parse(req.body);
    const user = (await pool.query('UPDATE users SET name = $1 WHERE id = $2 RETURNING *', [name, req.userId])).rows[0];
    if (!user) throw notFound('Account not found');
    res.json({ user: publicUser(user) });
  });

  // Permanently deletes the account and all its data (sessions, realm,
  // chests, inventory cascade with the user row).
  // Revokes Sign in with Apple first, as Apple asks; a failed revoke is
  // logged and does not stop the deletion.
  r.delete('/', async (req, res) => {
    const user = (await pool.query('SELECT apple_refresh_token, apple_client_id FROM users WHERE id = $1', [req.userId])).rows[0];
    if (user?.apple_refresh_token && appleTokens) {
      try {
        await appleTokens.revoke(user.apple_refresh_token, user.apple_client_id);
      } catch (e) {
        console.error('Apple token revoke failed:', e.message);
      }
    }
    await pool.query('DELETE FROM users WHERE id = $1', [req.userId]);
    res.status(204).end();
  });

  return r;
};
