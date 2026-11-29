/**
 * Récupère TOUTES les espèces observées dans un pays via l'API iNaturalist,
 * catégorie par catégorie, et génère un fichier JSON prêt à être importé
 * (npm run seed).
 *
 * Usage :
 *   node scripts/fetch-animals.js FR 6753          -> toutes les espèces
 *   node scripts/fetch-animals.js FR 6753 300      -> max 300 par catégorie (les plus observées)
 *   (code pays, place_id iNaturalist, plafond optionnel par catégorie)
 *
 * Trouver un place_id : https://api.inaturalist.org/v1/places/autocomplete?q=France
 */

const fs = require('fs');
const path = require('path');

const INAT_BASE_URL = 'https://api.inaturalist.org/v1';
const PER_PAGE = 500; // maximum accepté par l'API

// Mappe les grandes catégories iNaturalist vers nos silhouettes
const ICONIC_TAXON_TO_CATEGORY = {
  Mammalia: 'mammal',
  Aves: 'bird',
  Reptilia: 'reptile',
  Amphibia: 'amphibian',
  Actinopterygii: 'fish',
  Insecta: 'insect',
  Arachnida: 'arachnid',
  Mollusca: 'mollusk',
};

// Habitat générique par défaut selon la catégorie.
// TODO: à affiner plus tard avec une vraie donnée d'habitat par espèce (peu fiable via l'API).
const DEFAULT_HABITAT_BY_CATEGORY = {
  mammal: 'Forêt',
  bird: 'Ciel et arbres',
  reptile: 'Zones rocheuses',
  amphibian: 'Zones humides',
  fish: 'Eau douce ou mer',
  insect: 'Prairies et jardins',
  arachnid: 'Sous-bois',
  mollusk: 'Sol humide',
};

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

async function fetchPage(placeId, iconicTaxon, page) {
  // Un appel par grande catégorie : "Animalia" seul renvoie un groupe générique
  // qui ne correspond à aucune de nos catégories.
  // captive=false : exclut les animaux de zoo / élevage / domestiques (sinon on trouve
  // des lions "en France"). quality_grade=research : identification confirmée par la
  // communauté, ce qui écarte aussi les erreurs et les animaux captifs non signalés.
  const url =
    `${INAT_BASE_URL}/observations/species_counts?place_id=${placeId}` +
    `&iconic_taxa[]=${iconicTaxon}&captive=false&quality_grade=research` +
    `&per_page=${PER_PAGE}&page=${page}`;

  for (let attempt = 1; attempt <= 4; attempt++) {
    const response = await fetch(url, {
      headers: { 'User-Agent': 'PokedexAnimaux/0.1 (projet perso)' },
    });

    if (response.ok) return response.json();

    // Trop de requêtes / erreur serveur : on patiente puis on réessaie.
    if (response.status === 429 || response.status >= 500) {
      await sleep(3000 * attempt);
      continue;
    }
    throw new Error(`Erreur iNaturalist API: ${response.status} ${response.statusText}`);
  }
  throw new Error('iNaturalist ne répond pas après 4 tentatives');
}

function mapToAnimal(result, countryCode, category) {
  const taxon = result.taxon;

  return {
    id: taxon.id,
    name: taxon.preferred_common_name || taxon.name,
    scientificName: taxon.name,
    category,
    habitat: DEFAULT_HABITAT_BY_CATEGORY[category] || 'Inconnu',
    country: countryCode,
    photoUrl: taxon.default_photo ? taxon.default_photo.medium_url : null,
    observationsCount: result.count,
    wikipediaUrl: taxon.wikipedia_url || null,
    description: taxon.wikipedia_summary || null,
  };
}

async function fetchCategory(placeId, iconicTaxon, category, countryCode, cap) {
  const animals = [];
  let page = 1;
  let fetched = 0;
  let total = Infinity;

  while (fetched < total && (!cap || animals.length < cap)) {
    const data = await fetchPage(placeId, iconicTaxon, page);
    total = data.total_results;

    if (!data.results || data.results.length === 0) break;
    fetched += data.results.length;

    for (const result of data.results) {
      if (result.taxon.rank !== 'species') continue; // évite sous-espèces / variétés
      animals.push(mapToAnimal(result, countryCode, category));
    }

    console.log(`  ${category} : ${Math.min(fetched, total)} / ${total}`);
    page++;
    await sleep(1000); // reste poli avec l'API
  }

  return cap ? animals.slice(0, cap) : animals;
}

async function main() {
  const [, , countryCode, placeId, capArg] = process.argv;

  if (!countryCode || !placeId) {
    console.error('Usage: node fetch-animals.js <countryCode> <placeId> [maxParCategorie]');
    process.exit(1);
  }

  const cap = capArg ? parseInt(capArg, 10) : 0;
  console.log(
    `Récupération des espèces pour ${countryCode} (place_id=${placeId}), ` +
      (cap ? `max ${cap} par catégorie...` : 'toutes les espèces...')
  );

  const animals = [];
  for (const [iconicTaxon, category] of Object.entries(ICONIC_TAXON_TO_CATEGORY)) {
    animals.push(...(await fetchCategory(placeId, iconicTaxon, category, countryCode, cap)));
  }

  const outputDir = path.join(__dirname, '..', 'src', 'data');
  if (!fs.existsSync(outputDir)) {
    fs.mkdirSync(outputDir, { recursive: true });
  }

  const outputPath = path.join(outputDir, `animals-${countryCode.toLowerCase()}.json`);
  fs.writeFileSync(outputPath, JSON.stringify(animals));

  console.log(`${animals.length} animaux enregistrés dans ${outputPath}`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
