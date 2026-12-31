import { Router } from 'express';
import { z } from 'zod';
import { tx } from '../db.js';
import { badRequest, conflict, notFound } from '../errors.js';
import { BUILDINGS, DECORATIONS, GRID_SIZE, MAX_LEVEL, buildCost, realmLevel } from '../game/catalog.js';
import { publicUser } from './users.js';

const coord = z.number().int().min(0).max(GRID_SIZE - 1);
const buildBody = z.object({ key: z.string(), x: coord, y: coord });
const placeBody = z.object({ itemKey: z.string(), x: coord, y: coord });
const moveBody = z.object({ x: coord, y: coord });

const publicPlacement = (p) => ({ id: p.id, kind: p.kind, key: p.key, level: p.level, x: p.x, y: p.y });

const lockUser = async (db, id) => (await db.query('SELECT * FROM users WHERE id = $1 FOR UPDATE', [id])).rows[0];

const spend = async (db, user, cost) => {
  if (user.coins < cost.coins || user.gems < cost.gems) throw badRequest('Not enough coins or gems', 'insufficient_funds');
  return (await db.query(
    'UPDATE users SET coins = coins - $1, gems = gems - $2 WHERE id = $3 RETURNING *',
    [cost.coins, cost.gems, user.id]
  )).rows[0];
};

const insertPlacement = async (db, values) => {
  try {
    return (await db.query(
      'INSERT INTO placements (user_id, kind, key, level, x, y) VALUES ($1, $2, $3, 1, $4, $5) RETURNING *',
      values
    )).rows[0];
  } catch (e) {
    if (e.code === '23505') throw conflict('That tile is already used', 'tile_taken');
    throw e;
  }
};

export const realmRoutes = ({ pool }) => {
  const r = Router();

  const realmState = async (db, userId) => {
    const placements = (await db.query('SELECT * FROM placements WHERE user_id = $1 ORDER BY y, x', [userId])).rows;
    const inventory = (await db.query(
      'SELECT item_key, quantity FROM inventory WHERE user_id = $1 AND quantity > 0 ORDER BY item_key', [userId]
    )).rows;
    const level = realmLevel(placements);
    return {
      gridSize: GRID_SIZE,
      maxLevel: MAX_LEVEL,
      realmLevel: level,
      placements: placements.map(publicPlacement),
      inventory: inventory.map((i) => ({ key: i.item_key, name: DECORATIONS[i.item_key]?.name ?? i.item_key, quantity: i.quantity })),
      buildings: Object.entries(BUILDINGS).map(([key, b]) => ({
        key,
        name: b.name,
        unlockLevel: b.unlockLevel,
        unlocked: level >= b.unlockLevel,
        cost: buildCost(key, 1),
      })),
    };
  };

  r.get('/', async (req, res) => res.json(await realmState(pool, req.userId)));

  r.post('/build', async (req, res) => {
    const { key, x, y } = buildBody.parse(req.body);
    const b = BUILDINGS[key];
    if (!b) throw badRequest('Unknown building', 'unknown_building');
    const out = await tx(pool, async (db) => {
      const user = await lockUser(db, req.userId);
      const placements = (await db.query('SELECT kind, level FROM placements WHERE user_id = $1', [req.userId])).rows;
      if (realmLevel(placements) < b.unlockLevel) throw badRequest(`${b.name} unlocks at realm level ${b.unlockLevel}`, 'locked');
      const updated = await spend(db, user, buildCost(key, 1));
      const placement = await insertPlacement(db, [req.userId, 'building', key, x, y]);
      return { placement: publicPlacement(placement), user: publicUser(updated) };
    });
    res.status(201).json(out);
  });

  r.post('/:id/upgrade', async (req, res) => {
    const id = z.uuid().parse(req.params.id);
    const out = await tx(pool, async (db) => {
      const user = await lockUser(db, req.userId);
      const p = (await db.query(
        `SELECT * FROM placements WHERE id = $1 AND user_id = $2 AND kind = 'building' FOR UPDATE`, [id, req.userId]
      )).rows[0];
      if (!p) throw notFound('Building not found');
      if (p.level >= MAX_LEVEL) throw badRequest('Already at max level', 'max_level');
      const updated = await spend(db, user, buildCost(p.key, p.level + 1));
      const placement = (await db.query('UPDATE placements SET level = level + 1 WHERE id = $1 RETURNING *', [id])).rows[0];
      return { placement: publicPlacement(placement), user: publicUser(updated) };
    });
    res.json(out);
  });

  r.post('/place', async (req, res) => {
    const { itemKey, x, y } = placeBody.parse(req.body);
    if (!DECORATIONS[itemKey]) throw badRequest('Unknown item', 'unknown_item');
    const out = await tx(pool, async (db) => {
      const taken = await db.query(
        'UPDATE inventory SET quantity = quantity - 1 WHERE user_id = $1 AND item_key = $2 AND quantity > 0 RETURNING quantity',
        [req.userId, itemKey]
      );
      if (!taken.rows[0]) throw badRequest('You do not have this item', 'not_owned');
      return { placement: publicPlacement(await insertPlacement(db, [req.userId, 'decoration', itemKey, x, y])) };
    });
    res.status(201).json(out);
  });

  r.post('/:id/move', async (req, res) => {
    const id = z.uuid().parse(req.params.id);
    const { x, y } = moveBody.parse(req.body);
    try {
      const p = (await pool.query(
        'UPDATE placements SET x = $1, y = $2 WHERE id = $3 AND user_id = $4 RETURNING *', [x, y, id, req.userId]
      )).rows[0];
      if (!p) throw notFound('Placement not found');
      res.json({ placement: publicPlacement(p) });
    } catch (e) {
      if (e.code === '23505') throw conflict('That tile is already used', 'tile_taken');
      throw e;
    }
  });

  // Removing a decoration returns it to the inventory; buildings are demolished.
  r.delete('/:id', async (req, res) => {
    const id = z.uuid().parse(req.params.id);
    await tx(pool, async (db) => {
      const p = (await db.query('DELETE FROM placements WHERE id = $1 AND user_id = $2 RETURNING *', [id, req.userId])).rows[0];
      if (!p) throw notFound('Placement not found');
      if (p.kind === 'decoration') {
        await db.query(
          `INSERT INTO inventory (user_id, item_key, quantity) VALUES ($1, $2, 1)
           ON CONFLICT (user_id, item_key) DO UPDATE SET quantity = inventory.quantity + 1`,
          [req.userId, p.key]
        );
      }
    });
    res.status(204).end();
  });

  return r;
};
