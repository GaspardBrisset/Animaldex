// XP et niveaux : calculés à la volée à partir des captures, rien à stocker en base.

// XP gagnée par capture selon la rareté (hors catalogue = valeur d'un commun).
const XP_BY_RARITY = { common: 10, uncommon: 25, rare: 60, legendary: 150 };
const XP_OFF_CATALOG = 10;

// Coût pour passer du niveau L au niveau L+1 : 100, 150, 200, 250... (croissant).
function costOfLevel(level) {
  return 100 + 50 * (level - 1);
}

// XP cumulée nécessaire pour ATTEINDRE le niveau L (niveau 1 = 0 XP).
function xpToReach(level) {
  const n = level - 1;
  return 100 * n + 25 * n * (n - 1);
}

// Titre débloqué à partir d'un certain niveau (le dernier atteint est affiché).
const TITLES = [
  { level: 1, title: 'Curieux' },
  { level: 3, title: 'Apprenti naturaliste' },
  { level: 5, title: 'Pisteur' },
  { level: 8, title: 'Observateur' },
  { level: 12, title: 'Naturaliste' },
  { level: 16, title: 'Explorateur' },
  { level: 20, title: 'Expert' },
  { level: 25, title: 'Maître du Bestiaire' },
  { level: 30, title: 'Légende vivante' },
];

function titleForLevel(level) {
  let current = TITLES[0].title;
  for (const t of TITLES) if (level >= t.level) current = t.title;
  return current;
}

function xpFromCounts(byRarity, offCatalog) {
  let xp = offCatalog * XP_OFF_CATALOG;
  for (const [rarity, count] of Object.entries(byRarity)) xp += count * (XP_BY_RARITY[rarity] || 0);
  return xp;
}

function progressFromXp(xp) {
  let level = 1;
  while (xpToReach(level + 1) <= xp) level += 1;

  const floor = xpToReach(level);
  const next = xpToReach(level + 1);
  const nextTitle = TITLES.find((t) => t.level > level) || null;

  return {
    xp,
    level,
    title: titleForLevel(level),
    xpIntoLevel: xp - floor,
    xpForNextLevel: next - floor,
    nextTitle: nextTitle ? { level: nextTitle.level, title: nextTitle.title } : null,
  };
}

module.exports = { XP_BY_RARITY, TITLES, xpFromCounts, progressFromXp, xpToReach, costOfLevel };
