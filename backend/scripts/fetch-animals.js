/**
 * Récupère la liste des animaux les plus observés dans un pays via l'API iNaturalist
 * et génère un fichier JSON prêt à être servi par le backend.
 *
 * Usage :
 *   node scripts/fetch-animals.js FR 6753 100
 *   (code pays, place_id iNaturalist, nombre d'espèces à récupérer)
 *
 * Trouver un place_id : https://api.inaturalist.org/v1/places/autocomplete?q=France
 */

const fs = require('fs');
const path = require('path');

const INAT_BASE_URL = 'https://api.inaturalist.org/v1';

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

async function fetchSpeciesCounts(placeId, perPage) {
  const url = `${INAT_BASE_URL}/observations/species_counts?place_id=${placeId}&iconic_taxa[]=Animalia&per_page=${perPage}`;

  const response = await fetch(url, {
    headers: { 'User-Agent': 'PokedexAnimaux/0.1 (projet perso)' },
  });

  if (!response.ok) {
    throw new Error(`Erreur iNaturalist API: ${response.status} ${response.statusText}`);
  }

  const data = await response.json();
  return data.results;
}

function mapToAnimal(result, countryCode) {
  const taxon = result.taxon;
  const category = ICONIC_TAXON_TO_CATEGORY[taxon.iconic_taxon_name] || 'mammal';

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

async function main() {
  const [, , countryCode, placeId, perPageArg] = process.argv;

  if (!countryCode || !placeId) {
    console.error('Usage: node fetch-animals.js <countryCode> <placeId> [perPage]');
    process.exit(1);
  }

  const perPage = perPageArg ? parseInt(perPageArg, 10) : 100;

  console.log(`Récupération des espèces pour ${countryCode} (place_id=${placeId})...`);

  const results = await fetchSpeciesCounts(placeId, perPage);
  const animals = results
    .filter((r) => r.taxon.rank === 'species') // évite sous-espèces / variétés
    .map((r) => mapToAnimal(r, countryCode));

  const outputDir = path.join(__dirname, '..', 'src', 'data');
  if (!fs.existsSync(outputDir)) {
    fs.mkdirSync(outputDir, { recursive: true });
  }

  const outputPath = path.join(outputDir, `animals-${countryCode.toLowerCase()}.json`);
  fs.writeFileSync(outputPath, JSON.stringify(animals, null, 2));

  console.log(`${animals.length} animaux enregistrés dans ${outputPath}`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
