const prisma = require('../db');

// Seuils de pourcentage d'espèces capturées pour chaque palier de médaille.
const MEDAL_THRESHOLDS = [
  { tier: 'platinum', minPercent: 100 },
  { tier: 'gold', minPercent: 75 },
  { tier: 'silver', minPercent: 50 },
  { tier: 'bronze', minPercent: 25 },
];

function tierForPercentage(percent) {
  for (const { tier, minPercent } of MEDAL_THRESHOLDS) {
    if (percent >= minPercent) return tier;
  }
  return null; // pas encore de médaille
}

/**
 * Calcule, pour un utilisateur donné, sa progression et sa médaille
 * dans chaque pays qui a un catalogue d'espèces. Une espèce capturée compte
 * dans tous les pays dont le catalogue la contient.
 */
async function computeMedalsForUser(userId) {
  const [totals, captured] = await Promise.all([
    prisma.speciesCountry.groupBy({ by: ['country'], _count: { _all: true } }),
    prisma.speciesCountry.groupBy({
      by: ['country'],
      where: { species: { captures: { some: { userId } } } },
      _count: { _all: true },
    }),
  ]);

  const capturedByCountry = new Map(captured.map((r) => [r.country, r._count._all]));

  return totals
    .map(({ country, _count }) => {
      const totalSpecies = _count._all;
      const capturedCount = capturedByCountry.get(country) || 0;
      const percentage = totalSpecies > 0 ? (capturedCount / totalSpecies) * 100 : 0;

      return {
        country,
        totalSpecies,
        capturedCount,
        percentage: Math.round(percentage * 10) / 10,
        tier: tierForPercentage(percentage),
      };
    })
    .sort((a, b) => b.percentage - a.percentage);
}

module.exports = { computeMedalsForUser, MEDAL_THRESHOLDS };
