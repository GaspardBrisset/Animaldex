// Noms d'espèces dans la langue du joueur.
//
// La base garde le nom iNaturalist par défaut (anglais) dans Species.name. Pour une autre
// langue, on interroge iNaturalist (`locale=fr`) la première fois qu'un nom est demandé,
// puis on le garde dans la table SpeciesName : un nom n'est donc cherché qu'une fois par langue.
// Si iNaturalist ne répond pas, on garde le nom par défaut et on réessaiera plus tard.
const prisma = require('../db');

const SUPPORTED_LANGUAGES = ['fr', 'en', 'es', 'de', 'it', 'nl', 'pt'];
const DEFAULT_LANGUAGE = 'fr';
const INAT_TAXA_URL = 'https://api.inaturalist.org/v1/taxa';
const BATCH_SIZE = 30; // iNaturalist accepte jusqu'à 30 ids par appel

function isSupportedLanguage(language) {
  return SUPPORTED_LANGUAGES.includes(language);
}

/** Langue choisie par le joueur (français par défaut). */
async function getUserLocale(userId) {
  if (!userId) return DEFAULT_LANGUAGE; // route sans connexion (ex: identification)
  const user = await prisma.user.findUnique({ where: { id: userId }, select: { language: true } });
  return user && isSupportedLanguage(user.language) ? user.language : DEFAULT_LANGUAGE;
}

// Demande à iNaturalist le nom courant de plusieurs taxons dans une langue.
// Renvoie Map(id -> nom) pour les taxons obtenus ; les autres sont simplement absents.
async function fetchNamesFromInat(ids, locale) {
  const found = new Map();

  for (let i = 0; i < ids.length; i += BATCH_SIZE) {
    const batch = ids.slice(i, i + BATCH_SIZE);
    try {
      const response = await fetch(
        `${INAT_TAXA_URL}/${batch.join(',')}?locale=${locale}&per_page=${BATCH_SIZE}`,
        { headers: { 'User-Agent': 'PokedexAnimaux/0.1 (projet perso)' }, signal: AbortSignal.timeout(6000) }
      );
      if (!response.ok) continue;

      for (const taxon of (await response.json()).results || []) {
        found.set(taxon.id, taxon.preferred_common_name || null);
      }
    } catch (_) {
      // iNaturalist injoignable : on garde les noms par défaut, sans rien enregistrer.
    }
  }

  return found;
}

/**
 * Remplace le nom de chaque élément par sa version dans `locale`.
 * `items` = objets avec un identifiant de taxon (`idKey`, par défaut "id") et un `name`.
 * Renvoie une nouvelle liste du même ordre.
 */
async function localizeNames(items, locale, idKey = 'id') {
  if (!items.length || locale === 'en') return items;

  const ids = [...new Set(items.map((item) => item[idKey]))];

  const cached = await prisma.speciesName.findMany({ where: { locale, speciesId: { in: ids } } });
  const names = new Map(cached.map((row) => [row.speciesId, row.name]));

  const missing = ids.filter((id) => !names.has(id));
  if (missing.length > 0) {
    const fetched = await fetchNamesFromInat(missing, locale);
    const fallback = new Map(items.map((item) => [item[idKey], item.name]));

    const toStore = [];
    for (const [id, localName] of fetched) {
      // Pas de nom dans cette langue : on retient le nom par défaut pour ne pas redemander.
      const name = localName || fallback.get(id);
      if (!name) continue;
      names.set(id, name);
      toStore.push({ speciesId: id, locale, name });
    }

    if (toStore.length > 0) {
      await prisma.speciesName.createMany({ data: toStore, skipDuplicates: true });
    }
  }

  return items.map((item) => (names.has(item[idKey]) ? { ...item, name: names.get(item[idKey]) } : item));
}

module.exports = { SUPPORTED_LANGUAGES, DEFAULT_LANGUAGE, isSupportedLanguage, getUserLocale, localizeNames };
