// Shared helpers for reading users.

export const publicUser = (u) => ({
  id: u.id,
  email: u.email,
  name: u.name,
  coins: u.coins,
  gems: u.gems,
  chestProgress: u.chest_progress,
});

export const displayName = (u) => u.name?.trim() || `Player ${u.id.slice(0, 4).toUpperCase()}`;

export const getUser = async (db, id) => (await db.query('SELECT * FROM users WHERE id = $1', [id])).rows[0];
