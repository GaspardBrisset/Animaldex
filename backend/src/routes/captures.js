const express = require('express');
const multer = require('multer');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
const requireAuthFlexible = require('../middleware/requireAuthFlexible');
const { createOffCatalogSpecies } = require('../services/taxa');
const { computeProfileStats } = require('../services/profileStats');
const { getThresholds, rarityFor } = require('../services/rarity');
const { getUserLocale, localizeNames } = require('../services/names');

const router = express.Router();
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 8 * 1024 * 1024 }, // 8 Mo max par photo
});

// Liste des captures de l'utilisateur courant (sans les octets de l'image, juste les métadonnées)
router.get('/', requireAuth, async (req, res, next) => {
  try {
    const captures = await prisma.capture.findMany({
      where: { userId: req.userId },
      include: { species: true },
      orderBy: { capturedAt: 'desc' },
    });

    // On ne renvoie jamais photoData dans le JSON (trop lourd) : l'app charge
    // la photo séparément via GET /api/captures/:id/photo
    const species = await localizeNames(captures.map((c) => c.species), await getUserLocale(req.userId));
    const withoutBlobs = captures.map(({ photoData, ...rest }, i) => ({ ...rest, species: species[i] }));
    res.json(withoutBlobs);
  } catch (err) {
    next(err);
  }
});

// Créer/mettre à jour une capture, avec upload de la photo (multipart/form-data)
router.post('/', requireAuth, upload.single('photo'), async (req, res, next) => {
  try {
    const { animalId } = req.body;

    if (!animalId) {
      return res.status(400).json({ error: 'Le champ "animalId" est requis' });
    }

    let species = await prisma.species.findUnique({ where: { id: Number(animalId) } });
    if (!species) {
      // Animal absent du catalogue (ex: vu au zoo) : on l'ajoute "hors catalogue"
      // plutôt que de refuser la capture.
      try {
        species = await createOffCatalogSpecies(Number(animalId));
      } catch (err) {
        return res.status(err.status || 500).json({ error: err.message });
      }
    }

    const photoData = req.file ? req.file.buffer : undefined;
    const photoMimeType = req.file ? req.file.mimetype : undefined;

    // Progression avant/après : l'écart donne l'XP gagnée par cette capture
    // (0 si l'animal était déjà capturé et qu'on ne fait que changer la photo).
    const before = (await computeProfileStats(req.userId)).progress;

    const capture = await prisma.capture.upsert({
      where: {
        userId_speciesId: { userId: req.userId, speciesId: species.id },
      },
      update: {
        photoData: photoData ?? undefined,
        photoMimeType: photoMimeType ?? undefined,
      },
      create: {
        userId: req.userId,
        speciesId: species.id,
        photoData: photoData ?? null,
        photoMimeType: photoMimeType ?? null,
      },
      include: { species: { include: { countries: { select: { country: true, observationsCount: true } } } } },
    });

    const after = (await computeProfileStats(req.userId)).progress;

    // Rareté mesurée dans le pays où l'espèce est la plus observée (hors catalogue = commun).
    let rarity = 'common';
    if (capture.species.countries.length > 0) {
      const main = capture.species.countries.reduce((a, b) => (b.observationsCount > a.observationsCount ? b : a));
      rarity = rarityFor(main.observationsCount, await getThresholds(main.country));
    }

    const { photoData: _omit, ...captureWithoutBlob } = capture;
    const { countries, ...speciesFields } = capture.species;
    const [localizedSpecies] = await localizeNames(
      [{ ...speciesFields, rarity, countries: countries.map((c) => c.country).sort() }],
      await getUserLocale(req.userId)
    );
    captureWithoutBlob.species = localizedSpecies;
    captureWithoutBlob.reward = {
      rarity,
      xpGained: after.xp - before.xp,
      levelBefore: before.level,
      level: after.level,
      leveledUp: after.level > before.level,
      title: after.title,
      newTitle: after.title !== before.title ? after.title : null,
      progress: after,
    };
    res.status(201).json(captureWithoutBlob);
  } catch (err) {
    next(err);
  }
});

// Sert l'image brute stockée en base pour une capture donnée.
// Auth flexible (header ou ?token=) car utilisé directement dans Image.network.
router.get('/:id/photo', requireAuthFlexible, async (req, res, next) => {
  try {
    const capture = await prisma.capture.findUnique({ where: { id: Number(req.params.id) } });

    if (!capture || !capture.photoData) {
      return res.status(404).json({ error: 'Photo introuvable' });
    }

    // Seul le propriétaire de la capture peut voir sa photo perso pour l'instant.
    if (capture.userId !== req.userId) {
      return res.status(403).json({ error: 'Accès refusé' });
    }

    res.set('Content-Type', capture.photoMimeType || 'image/jpeg');
    res.send(capture.photoData);
  } catch (err) {
    next(err);
  }
});

module.exports = router;
