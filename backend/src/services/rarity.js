const prisma = require('../db');

// La rareté d'une espèce se déduit de sa popularité (nombre d'observations iNaturalist)
// dans le pays affiché : moins elle est observée, plus elle est rare.
// Rien à stocker en base : les seuils sont recalculés par pays et mis en cache.
//
//   Commun       : la moitié la plus observée
//   Peu commun   : les 30 % suivants
//   Rare         : les 15 % suivants
//   Légendaire   : les 5 % les moins observés
const TIERS = [
  { key: 'common', from: 0 },
  { key: 'uncommon', from: 0.5 },
  { key: 'rare', from: 0.8 },
  { key: 'legendary', from: 0.95 },
];

const CACHE_MS = 10 * 60 * 1000;
const cache = new Map(); // country -> { at, thresholds }

// Seuils décroissants : thresholds[i] = observations en dessous desquelles on passe au palier i+1.
async function getThresholds(country) {
  const hit = cache.get(country);
  if (hit && Date.now() - hit.at < CACHE_MS) return hit.thresholds;

  const rows = await prisma.speciesCountry.findMany({
    where: { country },
    select: { observationsCount: true },
    orderBy: { observationsCount: 'desc' },
  });

  const n = rows.length;
  const thresholds = n === 0
    ? []
    : TIERS.slice(1).map((t) => rows[Math.min(n - 1, Math.floor(t.from * n))].observationsCount);

  cache.set(country, { at: Date.now(), thresholds });
  return thresholds;
}

function rarityFor(observationsCount, thresholds) {
  if (thresholds.length === 0) return 'common';
  let tier = 0;
  for (let i = 0; i < thresholds.length; i++) {
    if (observationsCount <= thresholds[i]) tier = i + 1;
  }
  return TIERS[tier].key;
}

function invalidateRarity(country) {
  if (country) cache.delete(country);
  else cache.clear();
}

module.exports = { getThresholds, rarityFor, invalidateRarity };
