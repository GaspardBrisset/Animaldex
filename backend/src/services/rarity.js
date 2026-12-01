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
const pending = new Map(); // country -> Promise (évite les calculs en double simultanés)

// Seuils décroissants : thresholds[i] = observations en dessous desquelles on passe au palier i+1.
// On ne charge pas tout le catalogue : un count + 3 lectures ciblées (skip) sur l'index (country, observationsCount).
async function computeThresholds(country) {
  const n = await prisma.speciesCountry.count({ where: { country } });
  if (n === 0) return [];

  return Promise.all(
    TIERS.slice(1).map(async (t) => {
      const row = await prisma.speciesCountry.findFirst({
        where: { country },
        select: { observationsCount: true },
        orderBy: { observationsCount: 'desc' },
        skip: Math.min(n - 1, Math.floor(t.from * n)),
      });
      return row.observationsCount;
    })
  );
}

async function getThresholds(country) {
  const hit = cache.get(country);
  if (hit && Date.now() - hit.at < CACHE_MS) return hit.thresholds;

  if (!pending.has(country)) {
    pending.set(
      country,
      computeThresholds(country)
        .then((thresholds) => {
          cache.set(country, { at: Date.now(), thresholds });
          return thresholds;
        })
        .finally(() => pending.delete(country))
    );
  }
  return pending.get(country);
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
