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
 * dans chaque pays qui a des espèces au catalogue.
 */
async function computeMedalsForUser(userId) {
  const speciesByCountry = await prisma.species.groupBy({
    by: ['country'],
    _count: { id: true },
  });

  const captures = await prisma.capture.findMany({
    where: { userId },
    select: { species: { select: { country: true } } },
  });

  const capturedByCountry = {};
  for (const capture of captures) {
    const country = capture.species.country;
    capturedByCountry[country] = (capturedByCountry[country] || 0) + 1;
  }

  return speciesByCountry
    .map(({ country, _count }) => {
      const totalSpecies = _count.id;
      const capturedCount = capturedByCountry[country] || 0;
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
