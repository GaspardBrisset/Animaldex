/**
 * Importe les fichiers backend/src/data/animals-{pays}.json (générés par
 * scripts/fetch-animals.js) dans la table Species de la base de données.
 *
 * Usage : node prisma/seed.js
 */

const fs = require('fs');
const path = require('path');
const prisma = require('../src/db');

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

  let total = 0;

  for (const file of files) {
    const filePath = path.join(dataDir, file);
    const animals = JSON.parse(fs.readFileSync(filePath, 'utf-8'));

    for (const animal of animals) {
      await prisma.species.upsert({
        where: { id: animal.id },
        update: {
          name: animal.name,
          scientificName: animal.scientificName,
          category: animal.category,
          habitat: animal.habitat,
          country: animal.country,
          photoUrl: animal.photoUrl,
          observationsCount: animal.observationsCount,
          wikipediaUrl: animal.wikipediaUrl,
          description: animal.description,
        },
        create: {
          id: animal.id,
          name: animal.name,
          scientificName: animal.scientificName,
          category: animal.category,
          habitat: animal.habitat,
          country: animal.country,
          photoUrl: animal.photoUrl,
          observationsCount: animal.observationsCount,
          wikipediaUrl: animal.wikipediaUrl,
          description: animal.description,
        },
      });
      total++;
    }

    console.log(`${file} : ${animals.length} espèces importées`);
  }

  console.log(`Total : ${total} espèces dans la base.`);
}

main()
  .catch((err) => {
    console.error(err);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
