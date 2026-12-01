const prisma = require('../db');
const { getThresholds, rarityFor } = require('./rarity');
const { xpFromCounts, progressFromXp } = require('./xp');

/**
 * Statistiques détaillées d'un utilisateur (pour la fiche "toi vs ami") :
 * total, répartition par catégorie, par rareté, et progression par pays.
 */
async function computeProfileStats(userId) {
  const [captures, totals] = await Promise.all([
    prisma.capture.findMany({
      where: { userId },
      select: {
        species: {
          select: {
            category: true,
            countries: { select: { country: true, observationsCount: true } },
          },
        },
      },
    }),
    prisma.speciesCountry.groupBy({ by: ['country'], _count: { _all: true } }),
  ]);

  const totalByCountry = new Map(totals.map((t) => [t.country, t._count._all]));
  const byCategory = {};
  const byRarity = { common: 0, uncommon: 0, rare: 0, legendary: 0 };
  const capturedByCountry = new Map();
  let offCatalog = 0;
  const mains = [];

  for (const { species } of captures) {
    byCategory[species.category] = (byCategory[species.category] || 0) + 1;

    if (species.countries.length === 0) {
      offCatalog += 1; // pas de catalogue => pas de rareté calculable
      continue;
    }

    for (const link of species.countries) {
      capturedByCountry.set(link.country, (capturedByCountry.get(link.country) || 0) + 1);
    }

    // Rareté mesurée dans le pays où l'espèce est la plus observée.
    const main = species.countries.reduce((a, b) => (b.observationsCount > a.observationsCount ? b : a));
    mains.push(main);
  }

  // Seuils de chaque pays chargés en parallèle (une seule fois par pays), puis rareté calculée sans attente.
  const countries = [...new Set(mains.map((m) => m.country))];
  const thresholdsByCountry = new Map(
    await Promise.all(countries.map(async (c) => [c, await getThresholds(c)]))
  );
  for (const main of mains) {
    byRarity[rarityFor(main.observationsCount, thresholdsByCountry.get(main.country))] += 1;
  }

  const byCountry = [...capturedByCountry.entries()]
    .map(([country, captured]) => ({ country, captured, total: totalByCountry.get(country) || 0 }))
    .sort((a, b) => b.captured - a.captured);

  const progress = progressFromXp(xpFromCounts(byRarity, offCatalog));

  return { totalCaptured: captures.length, offCatalog, byCategory, byRarity, byCountry, progress };
}

module.exports = { computeProfileStats };
