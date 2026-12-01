const express = require('express');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
const { getThresholds, rarityFor } = require('../services/rarity');
const { getUserLocale, localizeNames } = require('../services/names');
const router = express.Router();

router.use(requireAuth);

const DEFAULT_LIMIT = 60;
const MAX_LIMIT = 200;

// Une espèce appartient au catalogue d'un pays via la table SpeciesCountry
// (elle peut être dans plusieurs pays). "Hors catalogue" = capturée par
// l'utilisateur mais absente du catalogue du pays affiché.

// Compteurs par catégorie pour un pays : alimente les onglets et la jauge de progression.
router.get('/summary', async (req, res, next) => {
  try {
    const country = (req.query.country || '').toString().toUpperCase();
    if (!country) {
      return res.status(400).json({ error: 'Le paramètre "country" est requis (ex: FR)' });
    }

    const [rows, offCatalog] = await Promise.all([
      prisma.$queryRaw`
        SELECT s.category AS category,
               COUNT(*) AS total,
               SUM(CASE WHEN c.id IS NOT NULL THEN 1 ELSE 0 END) AS captured
        FROM SpeciesCountry sc
        JOIN Species s ON s.id = sc.speciesId
        LEFT JOIN Capture c ON c.speciesId = s.id AND c.userId = ${req.userId}
        WHERE sc.country = ${country}
        GROUP BY s.category`,
      prisma.species.count({
        where: { captures: { some: { userId: req.userId } }, countries: { none: { country } } },
      }),
    ]);

    const categories = {};
    let total = 0;
    let captured = 0;

    for (const row of rows) {
      const categoryTotal = Number(row.total);
      const categoryCaptured = Number(row.captured);
      categories[row.category] = { total: categoryTotal, captured: categoryCaptured };
      total += categoryTotal;
      captured += categoryCaptured;
    }

    res.json({ country, total, captured, categories, offCatalog });
  } catch (err) {
    next(err);
  }
});

// Liste paginée des animaux d'un pays.
// Paramètres : country (requis), category, owned (all|owned|missing), q, page, limit,
// scope=offcatalog (animaux capturés qui ne font pas partie du catalogue de ce pays).
router.get('/', async (req, res, next) => {
  try {
    const country = (req.query.country || '').toString().toUpperCase();
    if (!country) {
      return res.status(400).json({ error: 'Le paramètre "country" est requis (ex: FR)' });
    }

    const category = req.query.category ? req.query.category.toString() : null;
    const owned = ['owned', 'missing'].includes(req.query.owned) ? req.query.owned : 'all';
    const query = (req.query.q || '').toString().trim();
    const page = Math.max(1, parseInt(req.query.page, 10) || 1);
    const limit = Math.min(MAX_LIMIT, Math.max(1, parseInt(req.query.limit, 10) || DEFAULT_LIMIT));
    const offCatalog = req.query.scope === 'offcatalog';

    // La recherche ne porte que sur les animaux découverts : les autres restent
    // anonymes ("???"), la recherche ne doit pas révéler leur nom.
    const searching = query.length > 0;
    const locale = await getUserLocale(req.userId);

    // Hors catalogue = forcément capturé : rien à "manquer" dans cette rubrique.
    if ((searching || offCatalog) && owned === 'missing') {
      return res.json({ country, animals: [], total: 0, page, limit, hasMore: false });
    }

    // Filtres portant sur la fiche de l'espèce.
    const speciesFilter = {};
    if (category && !offCatalog) speciesFilter.category = category;
    if (offCatalog || owned === 'owned' || searching) {
      speciesFilter.captures = { some: { userId: req.userId } };
    } else if (owned === 'missing') {
      speciesFilter.captures = { none: { userId: req.userId } };
    }
    if (searching) {
      // Noms déjà connus dans la langue du joueur (cache SpeciesName).
      const localMatches = await prisma.speciesName.findMany({
        where: { locale, name: { contains: query } },
        select: { speciesId: true },
        take: 500,
      });
      speciesFilter.OR = [
        { name: { contains: query } },
        { scientificName: { contains: query } },
        { id: { in: localMatches.map((m) => m.speciesId) } },
      ];
    }

    const skip = (page - 1) * limit;
    let total;
    let items; // [{ species, observationsCount }]

    if (offCatalog) {
      const where = { ...speciesFilter, countries: { none: { country } } };
      const [count, species] = await Promise.all([
        prisma.species.count({ where }),
        prisma.species.findMany({
          where,
          orderBy: [{ observationsCount: 'desc' }, { id: 'asc' }],
          skip,
          take: limit,
        }),
      ]);
      total = count;
      items = species.map((s) => ({ species: s, observationsCount: s.observationsCount }));
    } else {
      const where = { country, species: speciesFilter };
      const [count, links] = await Promise.all([
        prisma.speciesCountry.count({ where }),
        prisma.speciesCountry.findMany({
          where,
          orderBy: [{ observationsCount: 'desc' }, { speciesId: 'asc' }],
          skip,
          take: limit,
          include: { species: true },
        }),
      ]);
      total = count;
      items = links.map((l) => ({ species: l.species, observationsCount: l.observationsCount }));
    }

    const thresholds = await getThresholds(country);
    const speciesIds = items.map((i) => i.species.id);

    // Captures de l'utilisateur et pays de chaque espèce de la page, en deux requêtes.
    const [captures, countryLinks] = await Promise.all([
      prisma.capture.findMany({
        where: { userId: req.userId, speciesId: { in: speciesIds } },
        select: { id: true, speciesId: true, photoMimeType: true },
      }),
      prisma.speciesCountry.findMany({
        where: { speciesId: { in: speciesIds } },
        select: { speciesId: true, country: true },
      }),
    ]);

    const captureBySpeciesId = new Map(captures.map((c) => [c.speciesId, c]));
    const countriesBySpeciesId = new Map();
    for (const link of countryLinks) {
      if (!countriesBySpeciesId.has(link.speciesId)) countriesBySpeciesId.set(link.speciesId, []);
      countriesBySpeciesId.get(link.speciesId).push(link.country);
    }

    const animals = items.map(({ species, observationsCount }) => {
      const capture = captureBySpeciesId.get(species.id);
      const hasPhoto = Boolean(capture?.photoMimeType);
      return {
        ...species,
        observationsCount, // popularité dans le pays affiché
        rarity: rarityFor(observationsCount, thresholds),
        countries: (countriesBySpeciesId.get(species.id) || []).sort(),
        captured: Boolean(capture),
        userPhotoUrl: hasPhoto
          ? `${req.protocol}://${req.get('host')}/api/captures/${capture.id}/photo`
          : null,
      };
    });

    res.json({
      country,
      animals: await localizeNames(animals, locale),
      total,
      page,
      limit,
      hasMore: skip + items.length < total,
    });
  } catch (err) {
    next(err);
  }
});

router.get('/:id', async (req, res, next) => {
  try {
    const species = await prisma.species.findUnique({
      where: { id: Number(req.params.id) },
      include: { countries: { select: { country: true } } },
    });

    if (!species) {
      return res.status(404).json({ error: 'Espèce introuvable' });
    }

    const { countries, ...rest } = species;
    const [localized] = await localizeNames([rest], await getUserLocale(req.userId));
    const country = (req.query.country || '').toString().toUpperCase();
    const rarity = country ? rarityFor(rest.observationsCount, await getThresholds(country)) : undefined;
    res.json({ ...localized, rarity, countries: countries.map((c) => c.country).sort() });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
