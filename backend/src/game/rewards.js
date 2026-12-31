import { DECORATIONS } from './catalog.js';

export const MIN_PLANNED = 5;
export const MAX_PLANNED = 180;
export const COINS_PER_MINUTE = 2;
export const COMPLETION_BONUS = 0.2;
export const CHEST_EVERY_MINUTES = 60;
// A session counts as completed if it ends at most this early.
export const GRACE_SECONDS = 30;

/**
 * Settle a session from server timestamps only, so the client cannot
 * inflate its reward.
 */
export const settleSession = ({ startedAt, plannedMinutes, now }) => {
  const elapsedSec = Math.max(0, (now.getTime() - new Date(startedAt).getTime()) / 1000);
  const plannedSec = plannedMinutes * 60;
  const completed = elapsedSec + GRACE_SECONDS >= plannedSec;
  const minutes = completed ? plannedMinutes : Math.floor(elapsedSec / 60);
  const base = minutes * COINS_PER_MINUTE;
  // An abandoned session still pays half, so effort is never fully lost.
  const coins = completed ? Math.round(base * (1 + COMPLETION_BONUS)) : Math.floor(base / 2);
  return { completed, minutes, coins, chestMinutes: completed ? minutes : 0 };
};

const pick = (rng, items) => items[Math.floor(rng() * items.length)];

export const rollChest = (rng = Math.random) => {
  const coins = 50 + Math.floor(rng() * 101); // 50..150
  const gems = 1 + Math.floor(rng() * 3);     // 1..3
  let item = null;
  const roll = rng();
  if (roll < 0.05) item = pick(rng, keysOf('epic'));
  else if (roll < 0.2) item = pick(rng, keysOf('rare'));
  else if (roll < 0.5) item = pick(rng, keysOf('common'));
  return { coins, gems, item };
};

const keysOf = (rarity) => Object.keys(DECORATIONS).filter((k) => DECORATIONS[k].rarity === rarity);
