import { Router } from 'express';
import { z } from 'zod';
import { tx } from '../db.js';
import { conflict, notFound } from '../errors.js';
import { CHEST_EVERY_MINUTES, MAX_PLANNED, MIN_PLANNED, settleSession } from '../game/rewards.js';
import { publicUser } from './users.js';

const startBody = z.object({ plannedMinutes: z.number().int().min(MIN_PLANNED).max(MAX_PLANNED) });

const publicSession = (s) => ({
  id: s.id,
  plannedMinutes: s.planned_minutes,
  startedAt: s.started_at,
  endedAt: s.ended_at,
  minutes: s.minutes,
  status: s.status,
  coinsEarned: s.coins_earned,
});

export const focusRoutes = ({ pool, now }) => {
  const r = Router();

  r.get('/active', async (req, res) => {
    const s = (await pool.query(`SELECT * FROM focus_sessions WHERE user_id = $1 AND status = 'active'`, [req.userId])).rows[0];
    res.json({ session: s ? publicSession(s) : null, serverTime: now().toISOString() });
  });

  r.post('/start', async (req, res) => {
    const { plannedMinutes } = startBody.parse(req.body);
    const result = await pool.query(
      `INSERT INTO focus_sessions (user_id, planned_minutes, started_at) VALUES ($1, $2, $3)
       ON CONFLICT (user_id) WHERE status = 'active' DO NOTHING RETURNING *`,
      [req.userId, plannedMinutes, now()]
    );
    if (!result.rows[0]) throw conflict('A focus session is already running', 'session_active');
    res.status(201).json({ session: publicSession(result.rows[0]), serverTime: now().toISOString() });
  });

  // Ends the session. Rewards come from server time only: finishing early
  // counts as giving up and pays half.
  r.post('/:id/finish', async (req, res) => {
    const id = z.uuid().parse(req.params.id);
    const out = await tx(pool, async (db) => {
      const s = (await db.query(
        `SELECT * FROM focus_sessions WHERE id = $1 AND user_id = $2 AND status = 'active' FOR UPDATE`,
        [id, req.userId]
      )).rows[0];
      if (!s) throw notFound('No running session with this ID');
      const at = now();
      const result = settleSession({ startedAt: s.started_at, plannedMinutes: s.planned_minutes, now: at });
      const session = (await db.query(
        `UPDATE focus_sessions SET status = $1, ended_at = $2, minutes = $3, coins_earned = $4 WHERE id = $5 RETURNING *`,
        [result.completed ? 'completed' : 'abandoned', at, result.minutes, result.coins, id]
      )).rows[0];
      const user = (await db.query(
        `UPDATE users SET coins = coins + $1, chest_progress = chest_progress + $2 WHERE id = $3 RETURNING *`,
        [result.coins, result.chestMinutes, req.userId]
      )).rows[0];
      const chestsEarned = Math.floor(user.chest_progress / CHEST_EVERY_MINUTES);
      let finalUser = user;
      if (chestsEarned > 0) {
        await db.query(
          'INSERT INTO chests (user_id) SELECT $1 FROM generate_series(1, $2)',
          [req.userId, chestsEarned]
        );
        finalUser = (await db.query(
          'UPDATE users SET chest_progress = chest_progress - $1 WHERE id = $2 RETURNING *',
          [chestsEarned * CHEST_EVERY_MINUTES, req.userId]
        )).rows[0];
      }
      return { session: publicSession(session), chestsEarned, user: publicUser(finalUser) };
    });
    res.json(out);
  });

  r.get('/history', async (req, res) => {
    const rows = (await pool.query(
      `SELECT * FROM focus_sessions WHERE user_id = $1 AND status <> 'active' ORDER BY ended_at DESC LIMIT 30`,
      [req.userId]
    )).rows;
    res.json({ sessions: rows.map(publicSession) });
  });

  return r;
};
