const express = require('express');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
const { computeProfileStats } = require('../services/profileStats');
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

    const { progress } = await computeProfileStats(req.userId);

    res.json({ totalCaptured, byCountry, progress });
  } catch (err) {
    next(err);
  }
});

// Toi vs un ami : statistiques détaillées des deux (uniquement si l'amitié existe).
router.get('/friend/:friendId', async (req, res, next) => {
  try {
    const friendId = Number(req.params.friendId);

    const friendship = await prisma.friendship.findUnique({
      where: { userId_friendId: { userId: req.userId, friendId } },
      include: { friend: { select: { username: true } } },
    });

    if (!friendship) {
      return res.status(403).json({ error: 'Vous devez être amis pour voir ces statistiques' });
    }

    const [me, friend] = await Promise.all([
      computeProfileStats(req.userId),
      computeProfileStats(friendId),
    ]);

    res.json({ friendUsername: friendship.friend.username, me, friend });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
