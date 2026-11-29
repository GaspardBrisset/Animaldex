const express = require('express');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
const router = express.Router();

router.use(requireAuth);

router.get('/', async (req, res, next) => {
  try {
    const [totalCaptured, byCountryRows] = await Promise.all([
      prisma.capture.count({ where: { userId: req.userId } }),
      // Nombre d'espèces capturées présentes dans le catalogue de chaque pays.
      prisma.speciesCountry.groupBy({
        by: ['country'],
        where: { species: { captures: { some: { userId: req.userId } } } },
        _count: { _all: true },
      }),
    ]);

    const byCountry = byCountryRows
      .map((r) => ({ country: r.country, count: r._count._all }))
      .sort((a, b) => b.count - a.count);

    res.json({ totalCaptured, byCountry });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
