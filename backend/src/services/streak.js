// Séries quotidiennes et quête du jour, calculées à partir des dates de capture.
// Les jours sont comptés en heure de Paris (une capture à 00h30 compte pour le nouveau jour).
const TZ = 'Europe/Paris';
const dayFormat = new Intl.DateTimeFormat('en-CA', { timeZone: TZ }); // YYYY-MM-DD

function dayKey(date) {
  return dayFormat.format(date);
}

function shiftDay(key, delta) {
  const d = new Date(`${key}T12:00:00Z`);
  d.setUTCDate(d.getUTCDate() + delta);
  return d.toISOString().slice(0, 10);
}

/** Série en cours, meilleure série, et "capturé aujourd'hui" à partir des dates de capture. */
function computeStreak(capturedAtDates, now = new Date()) {
  const days = new Set(capturedAtDates.map(dayKey));
  const today = dayKey(now);

  // La série reste vivante tant qu'on a capturé aujourd'hui OU hier.
  let cursor = days.has(today) ? today : shiftDay(today, -1);
  let current = 0;
  while (days.has(cursor)) {
    current += 1;
    cursor = shiftDay(cursor, -1);
  }

  let best = 0;
  let run = 0;
  let previous = null;
  for (const d of [...days].sort()) {
    run = previous && shiftDay(previous, 1) === d ? run + 1 : 1;
    if (run > best) best = run;
    previous = d;
  }

  return { current, best, capturedToday: days.has(today) };
}

// Quêtes possibles : une est tirée chaque jour, toujours la même pour un joueur ce jour-là.
const CATEGORY_LABELS = {
  mammal: 'un mammifère',
  bird: 'un oiseau',
  reptile: 'un reptile',
  amphibian: 'un amphibien',
  fish: 'un poisson',
  insect: 'un insecte',
  arachnid: 'un arachnide',
  mollusk: 'un mollusque',
};

const QUESTS = [
  { id: 'any-1', label: 'Capture un animal aujourd\'hui', target: 1, category: null },
  { id: 'any-2', label: 'Capture 2 animaux aujourd\'hui', target: 2, category: null },
  { id: 'any-3', label: 'Capture 3 animaux aujourd\'hui', target: 3, category: null },
  ...Object.entries(CATEGORY_LABELS).map(([category, noun]) => ({
    id: `cat-${category}`,
    label: `Trouve ${noun} aujourd'hui`,
    target: 1,
    category,
  })),
];

function hashString(str) {
  let h = 0;
  for (let i = 0; i < str.length; i++) h = (h * 31 + str.charCodeAt(i)) >>> 0;
  return h;
}

/** Quête du jour + progression, à partir des captures faites aujourd'hui ({ category, capturedAt }). */
function dailyQuest(userId, todaysCaptures, now = new Date()) {
  const today = dayKey(now);
  const quest = QUESTS[hashString(`${userId}:${today}`) % QUESTS.length];
  const progress = todaysCaptures.filter((c) => !quest.category || c.category === quest.category).length;

  return {
    id: quest.id,
    label: quest.label,
    category: quest.category,
    target: quest.target,
    progress: Math.min(progress, quest.target),
    done: progress >= quest.target,
  };
}

module.exports = { computeStreak, dailyQuest, dayKey };
