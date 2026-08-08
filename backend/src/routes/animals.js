const express = require('express');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
const router = express.Router();

router.use(requireAuth);

router.get('/', async (req, res, next) => {
  try {
    const { country } = req.query;
    if (!country) {
      return res.status(400).json({ error: 'Le paramètre "country" est requis (ex: FR)' });
    }

    const species = await prisma.species.findMany({
      where: { country: country.toUpperCase() },
      orderBy: { observationsCount: 'desc' },
    });

    const captures = await prisma.capture.findMany({
      where: { userId: req.userId },
      select: { id: true, speciesId: true, photoMimeType: true },
    });
    const captureBySpeciesId = new Map(captures.map((c) => [c.speciesId, c]));

    const animals = species.map((s) => {
      const capture = captureBySpeciesId.get(s.id);
      const hasPhoto = Boolean(capture?.photoMimeType);
      return {
        ...s,
        captured: Boolean(capture),
        userPhotoUrl: hasPhoto
          ? `${req.protocol}://${req.get('host')}/api/captures/${capture.id}/photo`
          : null,
      };
    });

    res.json({ country, animals });
  } catch (err) {
    next(err);
  }
});

router.get('/:id', async (req, res, next) => {
  try {
    const species = await prisma.species.findUnique({
      where: { id: Number(req.params.id) },
    });

    if (!species) {
      return res.status(404).json({ error: 'Espèce introuvable' });
    }

    res.json(species);
  } catch (err) {
    next(err);
  }
});

module.exports = router;
