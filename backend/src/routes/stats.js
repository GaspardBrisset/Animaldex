const express = require('express');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
const router = express.Router();

router.use(requireAuth);

router.get('/', async (req, res, next) => {
  try {
    const captures = await prisma.capture.findMany({
      where: { userId: req.userId },
      select: { species: { select: { country: true } } },
    });

    const countByCountry = {};
    for (const capture of captures) {
      const country = capture.species.country;
      countByCountry[country] = (countByCountry[country] || 0) + 1;
    }

    const byCountry = Object.entries(countByCountry)
      .map(([country, count]) => ({ country, count }))
      .sort((a, b) => b.count - a.count);

    res.json({
      totalCaptured: captures.length,
      byCountry,
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
