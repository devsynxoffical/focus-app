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

const TITLES = ['Brave', 'Bold', 'Swift', 'Noble', 'Golden', 'Silver', 'Royal', 'Wise', 'Steady', 'Bright', 'Mighty', 'Calm'];
const NOUNS = ['Knight', 'Falcon', 'Squire', 'Ranger', 'Archer', 'Lion', 'Fox', 'Owl', 'Builder', 'Scholar', 'Guardian', 'Dragon'];

/** A made-up public name, so no real name reaches the leaderboard. */
export const randomPlayerName = (rng = Math.random) =>
  `${TITLES[Math.floor(rng() * TITLES.length)]} ${NOUNS[Math.floor(rng() * NOUNS.length)]} ${10 + Math.floor(rng() * 90)}`;
