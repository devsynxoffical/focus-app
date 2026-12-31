// Static game data. Costs are per level: level n costs base * n.

export const GRID_SIZE = 6;
export const MAX_LEVEL = 5;

export const BUILDINGS = {
  cottage:    { name: 'Cottage',    coins: 60,  gems: 0, unlockLevel: 0 },
  farm:       { name: 'Farm',       coins: 90,  gems: 0, unlockLevel: 0 },
  well:       { name: 'Well',       coins: 120, gems: 0, unlockLevel: 2 },
  library:    { name: 'Library',    coins: 200, gems: 1, unlockLevel: 4 },
  market:     { name: 'Market',     coins: 260, gems: 1, unlockLevel: 6 },
  watchtower: { name: 'Watchtower', coins: 320, gems: 2, unlockLevel: 9 },
  keep:       { name: 'Keep',       coins: 500, gems: 3, unlockLevel: 12 },
};

export const DECORATIONS = {
  lantern:  { name: 'Lantern',  rarity: 'common' },
  bench:    { name: 'Bench',    rarity: 'common' },
  garden:   { name: 'Garden',   rarity: 'common' },
  banner:   { name: 'Banner',   rarity: 'rare' },
  fountain: { name: 'Fountain', rarity: 'rare' },
  statue:   { name: 'Statue',   rarity: 'epic' },
};

export const buildCost = (key, level) => {
  const b = BUILDINGS[key];
  return { coins: b.coins * level, gems: b.gems * level };
};

// Realm level = sum of building levels. It unlocks new building types.
export const realmLevel = (placements) =>
  placements.filter((p) => p.kind === 'building').reduce((sum, p) => sum + p.level, 0);
