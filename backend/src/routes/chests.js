import { Router } from 'express';
import { z } from 'zod';
import { tx } from '../db.js';
import { notFound } from '../errors.js';
import { DECORATIONS } from '../game/catalog.js';
import { CHEST_EVERY_MINUTES, rollChest } from '../game/rewards.js';
import { getUser, publicUser } from './users.js';

export const chestRoutes = ({ pool, rng }) => {
  const r = Router();

  r.get('/', async (req, res) => {
    const user = await getUser(pool, req.userId);
    const chests = (await pool.query(
      `SELECT id, earned_at, opened_at, reward FROM chests WHERE user_id = $1
        ORDER BY opened_at IS NOT NULL, earned_at DESC LIMIT 50`,
      [req.userId]
    )).rows;
    res.json({
      progressMinutes: user.chest_progress,
      chestEveryMinutes: CHEST_EVERY_MINUTES,
      chests: chests.map((c) => ({ id: c.id, earnedAt: c.earned_at, openedAt: c.opened_at, reward: c.reward })),
    });
  });

  r.post('/:id/open', async (req, res) => {
    const id = z.uuid().parse(req.params.id);
    const out = await tx(pool, async (db) => {
      const chest = (await db.query(
        'SELECT * FROM chests WHERE id = $1 AND user_id = $2 AND opened_at IS NULL FOR UPDATE', [id, req.userId]
      )).rows[0];
      if (!chest) throw notFound('No unopened chest with this ID');
      const roll = rollChest(rng);
      const reward = { coins: roll.coins, gems: roll.gems, item: roll.item ? { key: roll.item, name: DECORATIONS[roll.item].name, rarity: DECORATIONS[roll.item].rarity } : null };
      await db.query('UPDATE chests SET opened_at = now(), reward = $1 WHERE id = $2', [reward, id]);
      const user = (await db.query(
        'UPDATE users SET coins = coins + $1, gems = gems + $2 WHERE id = $3 RETURNING *', [roll.coins, roll.gems, req.userId]
      )).rows[0];
      if (roll.item) {
        await db.query(
          `INSERT INTO inventory (user_id, item_key, quantity) VALUES ($1, $2, 1)
           ON CONFLICT (user_id, item_key) DO UPDATE SET quantity = inventory.quantity + 1`,
          [req.userId, roll.item]
        );
      }
      return { reward, user: publicUser(user) };
    });
    res.json(out);
  });

  return r;
};
