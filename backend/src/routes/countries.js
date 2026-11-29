const express = require('express');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
const router = express.Router();

router.use(requireAuth);

// Pays affiché par défaut : toujours proposé.
const DEFAULT_COUNTRY = 'FR';

// Noms d'affichage des pays. Un pays n'a de catalogue que si on a importé ses espèces
// (node scripts/fetch-animals.js <code> <place_id> puis npm run seed).
const COUNTRY_NAMES = {
  FR: 'France',
  BE: 'Belgique',
  CH: 'Suisse',
  CA: 'Canada',
};

const byName = (a, b) => {
  if (a.code === DEFAULT_COUNTRY) return -1; // la France reste toujours en premier
  if (b.code === DEFAULT_COUNTRY) return 1;
  return a.name.localeCompare(b.name, 'fr');
};

/**
 * Pays proposés à l'utilisateur : la France par défaut, puis chaque pays dont le
 * catalogue contient au moins une espèce qu'il a déjà capturée (ex: un renard pris
 * en France ouvre aussi la Belgique). Avec ?all=true : tous les pays qui ont un
 * catalogue (utile pour choisir son "pays principal" dans le profil).
 */
router.get('/', async (req, res, next) => {
  try {
    const all = req.query.all === 'true';

    const rows = all
      ? await prisma.speciesCountry.groupBy({ by: ['country'] })
      : await prisma.speciesCountry.groupBy({
          by: ['country'],
          where: { species: { captures: { some: { userId: req.userId } } } },
        });

    const codes = new Set(rows.map((r) => r.country));
    codes.add(DEFAULT_COUNTRY);

    const countries = [...codes]
      .map((code) => ({ code, name: COUNTRY_NAMES[code] || code }))
      .sort(byName);

    res.json(countries);
  } catch (err) {
    next(err);
  }
});

module.exports = router;
