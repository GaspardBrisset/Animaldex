/**
 * Importe les fichiers backend/src/data/animals-{pays}.json (générés par
 * scripts/fetch-animals.js) : fiches dans Species, appartenance au pays dans
 * SpeciesCountry (une espèce peut être dans plusieurs pays).
 * Rejouable sans risque : l'existant est mis à jour, le nouveau ajouté, les
 * captures ne sont jamais touchées.
 *
 * Usage : node prisma/seed.js
 */

const fs = require('fs');
const path = require('path');
const prisma = require('../src/db');

const CREATE_CHUNK = 500;
const UPDATE_CHUNK = 100;
const DELETE_CHUNK = 1000;

function chunk(array, size) {
  const chunks = [];
  for (let i = 0; i < array.length; i += size) chunks.push(array.slice(i, i + size));
  return chunks;
}

// Fiche de l'espèce (sans le pays : il vit dans SpeciesCountry).
function toSpeciesData(animal) {
  return {
    name: animal.name,
    scientificName: animal.scientificName,
    category: animal.category,
    habitat: animal.habitat,
    photoUrl: animal.photoUrl,
    observationsCount: animal.observationsCount,
    wikipediaUrl: animal.wikipediaUrl,
    description: animal.description,
  };
}

async function importCountryFile(file, existingIds) {
  const animals = JSON.parse(fs.readFileSync(path.join(__dirname, '..', 'src', 'data', file), 'utf-8'));
  // Un même taxon ne doit apparaître qu'une fois (id = clé primaire).
  const unique = [...new Map(animals.map((a) => [a.id, a])).values()];
  const country = unique[0]?.country;
  if (!country) return 0;

  // 1. Fiches : création des nouvelles, mise à jour des existantes.
  const toCreate = unique.filter((a) => !existingIds.has(a.id));
  const toUpdate = unique.filter((a) => existingIds.has(a.id));

  for (const rows of chunk(toCreate, CREATE_CHUNK)) {
    await prisma.species.createMany({
      data: rows.map((a) => ({ id: a.id, country, ...toSpeciesData(a) })),
      skipDuplicates: true,
    });
  }
  for (const rows of chunk(toUpdate, UPDATE_CHUNK)) {
    await prisma.$transaction(
      rows.map((a) => prisma.species.update({ where: { id: a.id }, data: toSpeciesData(a) }))
    );
  }
  toCreate.forEach((a) => existingIds.add(a.id));

  // 2. Appartenance au pays : ajout des nouvelles, mise à jour de la popularité.
  const linked = new Set(
    (await prisma.speciesCountry.findMany({ where: { country }, select: { speciesId: true } })).map(
      (r) => r.speciesId
    )
  );
  const newLinks = unique.filter((a) => !linked.has(a.id));
  const oldLinks = unique.filter((a) => linked.has(a.id));

  for (const rows of chunk(newLinks, CREATE_CHUNK)) {
    await prisma.speciesCountry.createMany({
      data: rows.map((a) => ({ speciesId: a.id, country, observationsCount: a.observationsCount })),
      skipDuplicates: true,
    });
  }
  for (const rows of chunk(oldLinks, UPDATE_CHUNK)) {
    await prisma.$transaction(
      rows.map((a) =>
        prisma.speciesCountry.update({
          where: { speciesId_country: { speciesId: a.id, country } },
          data: { observationsCount: a.observationsCount },
        })
      )
    );
  }

  // 3. Nettoyage : espèces qui ne sont plus dans le catalogue de ce pays.
  const keepIds = new Set(unique.map((a) => a.id));
  const staleIds = [...linked].filter((id) => !keepIds.has(id));
  for (const ids of chunk(staleIds, DELETE_CHUNK)) {
    await prisma.speciesCountry.deleteMany({ where: { country, speciesId: { in: ids } } });
  }

  console.log(
    `${file} (${country}) : ${toCreate.length} espèces nouvelles, ` +
      `${newLinks.length} liées au pays, ${staleIds.length} retirées du pays`
  );
  return unique.length;
}

async function main() {
  const dataDir = path.join(__dirname, '..', 'src', 'data');

  if (!fs.existsSync(dataDir)) {
    console.log('Aucun fichier de données trouvé. Lance d\'abord scripts/fetch-animals.js.');
    return;
  }

  const files = fs.readdirSync(dataDir).filter((f) => f.endsWith('.json'));
  if (files.length === 0) {
    console.log('Aucun fichier animals-*.json trouvé dans backend/src/data.');
    return;
  }

  const existingIds = new Set((await prisma.species.findMany({ select: { id: true } })).map((s) => s.id));

  let total = 0;
  for (const file of files) total += await importCountryFile(file, existingIds);

  // Espèces orphelines (plus dans aucun pays) et jamais capturées : on les supprime.
  // Celles ajoutées hors catalogue lors d'une capture sont protégées par leur capture.
  const orphans = await prisma.species.deleteMany({
    where: { countries: { none: {} }, captures: { none: {} } },
  });

  console.log(`Total traité : ${total} lignes pays/espèce, ${orphans.count} espèces orphelines supprimées.`);
}

main()
  .catch((err) => {
    console.error(err);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
