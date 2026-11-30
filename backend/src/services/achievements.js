// Succès : chaque succès a plusieurs paliers (ex. 10 / 25 / 50 oiseaux). Tout est calculé
// à la volée à partir des stats du joueur, rien n'est stocké.

const CATEGORY_ACHIEVEMENTS = [
  { category: 'bird', id: 'birds', title: 'Ornithologue', description: 'Oiseaux capturés', icon: 'bird', tiers: [10, 25, 50] },
  { category: 'mammal', id: 'mammals', title: 'Mammalogiste', description: 'Mammifères capturés', icon: 'mammal', tiers: [10, 25, 50] },
  { category: 'reptile', id: 'reptiles', title: 'Herpétologue', description: 'Reptiles capturés', icon: 'reptile', tiers: [5, 15, 30] },
  { category: 'amphibian', id: 'amphibians', title: 'Batracologue', description: 'Amphibiens capturés', icon: 'amphibian', tiers: [3, 8, 15] },
  { category: 'fish', id: 'fish', title: 'Ichtyologue', description: 'Poissons capturés', icon: 'fish', tiers: [5, 15, 30] },
  { category: 'insect', id: 'insects', title: 'Entomologiste', description: 'Insectes capturés', icon: 'insect', tiers: [10, 30, 60] },
  { category: 'arachnid', id: 'arachnids', title: 'Arachnologue', description: 'Arachnides capturés', icon: 'arachnid', tiers: [3, 8, 15] },
  { category: 'mollusk', id: 'mollusks', title: 'Malacologue', description: 'Mollusques capturés', icon: 'mollusk', tiers: [3, 8, 15] },
];

function buildDefinitions(stats, streak) {
  return [
    { id: 'collector', title: 'Collectionneur', description: 'Animaux capturés', icon: 'collection', tiers: [1, 10, 25, 50, 100, 250, 500], value: stats.totalCaptured },
    ...CATEGORY_ACHIEVEMENTS.map((a) => ({ ...a, value: stats.byCategory[a.category] || 0 })),
    { id: 'legend-hunter', title: 'Chasseur de légendes', description: 'Animaux légendaires', icon: 'legendary', tiers: [1, 3, 10], value: stats.byRarity.legendary || 0 },
    { id: 'sharp-eye', title: 'Œil de lynx', description: 'Animaux rares', icon: 'rare', tiers: [5, 15, 30], value: stats.byRarity.rare || 0 },
    { id: 'globe-trotter', title: 'Globe-trotter', description: 'Pays visités', icon: 'globe', tiers: [2, 3, 5], value: stats.byCountry.length },
    { id: 'regular', title: 'Assidu', description: 'Jours de suite (meilleure série)', icon: 'streak', tiers: [3, 7, 30], value: streak.best },
    { id: 'progress', title: 'Progression', description: 'Niveau atteint', icon: 'level', tiers: [5, 10, 20, 30], value: stats.progress.level },
  ];
}

function computeAchievements(stats, streak) {
  return buildDefinitions(stats, streak).map(({ category, ...a }) => {
    const reached = a.tiers.filter((t) => a.value >= t).length;
    return {
      ...a,
      tierReached: reached,
      tierCount: a.tiers.length,
      nextTarget: reached < a.tiers.length ? a.tiers[reached] : null,
    };
  });
}

module.exports = { computeAchievements };
