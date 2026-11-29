/**
 * Création à la volée d'une espèce absente du catalogue (ex: un lion pris en photo
 * au zoo). Les infos viennent de l'API iNaturalist ; l'espèce est rangée sous un
 * pays spécial, ce qui la fait apparaître dans la rubrique "Hors catalogue".
 */

const prisma = require('../db');

// Pays factice des espèces ajoutées hors catalogue. À exclure des listes de pays,
// des médailles, etc. (ce n'est pas un vrai pays).
const OFF_CATALOG_COUNTRY = 'XX';

// Même correspondance que scripts/fetch-animals.js, + "Animalia" (animaux sans
// grande catégorie : crustacés, vers, etc.) rangés dans "other".
const ICONIC_TAXON_TO_CATEGORY = {
  Mammalia: 'mammal',
  Aves: 'bird',
  Reptilia: 'reptile',
  Amphibia: 'amphibian',
  Actinopterygii: 'fish',
  Insecta: 'insect',
  Arachnida: 'arachnid',
  Mollusca: 'mollusk',
  Animalia: 'other',
};

const DEFAULT_HABITAT_BY_CATEGORY = {
  mammal: 'Forêt',
  bird: 'Ciel et arbres',
  reptile: 'Zones rocheuses',
  amphibian: 'Zones humides',
  fish: 'Eau douce ou mer',
  insect: 'Prairies et jardins',
  arachnid: 'Sous-bois',
  mollusk: 'Sol humide',
  other: 'Inconnu',
};

function httpError(status, message) {
  const error = new Error(message);
  error.status = status;
  return error;
}

/**
 * Récupère le taxon sur iNaturalist et l'enregistre en base sous le pays "hors catalogue".
 * Lève une erreur avec `status` (404 / 422 / 502) et un message lisible par l'utilisateur.
 */
async function createOffCatalogSpecies(taxonId) {
  let response;
  try {
    response = await fetch(`https://api.inaturalist.org/v1/taxa/${taxonId}`, {
      headers: { 'User-Agent': 'PokedexAnimaux/0.1 (projet perso)' },
    });
  } catch (_) {
    throw httpError(502, 'iNaturalist est injoignable, réessaie dans un instant.');
  }

  if (!response.ok) {
    throw httpError(502, 'iNaturalist est injoignable, réessaie dans un instant.');
  }

  const taxon = (await response.json()).results?.[0];
  if (!taxon) {
    throw httpError(404, 'Espèce introuvable sur iNaturalist.');
  }

  const category = ICONIC_TAXON_TO_CATEGORY[taxon.iconic_taxon_name];
  if (!category) {
    throw httpError(422, 'Ce n\'est pas un animal : seules les espèces animales peuvent être capturées.');
  }

  const data = {
    name: taxon.preferred_common_name || taxon.name,
    scientificName: taxon.name,
    category,
    habitat: DEFAULT_HABITAT_BY_CATEGORY[category],
    country: OFF_CATALOG_COUNTRY,
    photoUrl: taxon.default_photo ? taxon.default_photo.medium_url : null,
    observationsCount: taxon.observations_count || 0,
    wikipediaUrl: taxon.wikipedia_url || null,
    description: taxon.wikipedia_summary || null,
  };

  // upsert : deux captures simultanées de la même espèce ne doivent pas se heurter.
  return prisma.species.upsert({
    where: { id: taxon.id },
    update: {},
    create: { id: taxon.id, ...data },
  });
}

module.exports = { createOffCatalogSpecies, OFF_CATALOG_COUNTRY };
