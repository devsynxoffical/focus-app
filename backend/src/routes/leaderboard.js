import { Router } from 'express';
import { z } from 'zod';
import { displayName } from './users.js';

const query = z.object({ period: z.enum(['week', 'all']).default('week') });

export const leaderboardRoutes = ({ pool, now }) => {
  const r = Router();

  r.get('/', async (req, res) => {
    const { period } = query.parse(req.query);
    const since = period === 'week' ? new Date(now().getTime() - 7 * 864e5) : new Date(0);
    const ranked = `
      WITH totals AS (
        SELECT u.id, u.name, COALESCE(SUM(s.minutes), 0)::int AS minutes
          FROM users u
          JOIN focus_sessions s ON s.user_id = u.id AND s.status = 'completed' AND s.ended_at >= $1
         GROUP BY u.id
      )
      SELECT id, name, minutes, RANK() OVER (ORDER BY minutes DESC)::int AS rank FROM totals`;
    const top = (await pool.query(`${ranked} ORDER BY rank, id LIMIT 50`, [since])).rows;
    const me = (await pool.query(`SELECT * FROM (${ranked}) t WHERE id = $2`, [since, req.userId])).rows[0];
    res.json({
      period,
      entries: top.map((e) => ({ rank: e.rank, name: displayName(e), minutes: e.minutes, isMe: e.id === req.userId })),
      me: me ? { rank: me.rank, minutes: me.minutes } : { rank: null, minutes: 0 },
    });
  });

  return r;
};
