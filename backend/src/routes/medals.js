const express = require('express');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
const { computeMedalsForUser } = require('../services/medals');

const router = express.Router();

router.use(requireAuth);

// Mes médailles
router.get('/', async (req, res, next) => {
  try {
    const medals = await computeMedalsForUser(req.userId);
    res.json(medals);
  } catch (err) {
    next(err);
  }
});

// Médailles d'un ami (uniquement si la relation d'amitié existe)
router.get('/:friendId', async (req, res, next) => {
  try {
    const friendId = Number(req.params.friendId);

    const friendship = await prisma.friendship.findUnique({
      where: { userId_friendId: { userId: req.userId, friendId } },
    });

    if (!friendship) {
      return res.status(403).json({ error: 'Vous devez être amis pour voir ces médailles' });
    }

    const medals = await computeMedalsForUser(friendId);
    res.json(medals);
  } catch (err) {
    next(err);
  }
});

module.exports = router;
