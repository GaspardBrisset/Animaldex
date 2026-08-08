const express = require('express');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
const router = express.Router();

router.use(requireAuth);

router.get('/', async (req, res, next) => {
  try {
    const friendships = await prisma.friendship.findMany({
      where: { userId: req.userId },
      include: { friend: true },
    });

    const friends = await Promise.all(
      friendships.map(async (f) => {
        const capturedCount = await prisma.capture.count({ where: { userId: f.friendId } });
        const latestCapture = await prisma.capture.findFirst({
          where: { userId: f.friendId },
          orderBy: { capturedAt: 'desc' },
          select: { species: { select: { name: true } } },
        });

        return {
          id: f.friend.id,
          username: f.friend.username,
          friendCode: f.friend.friendCode,
          avatarUrl: f.friend.avatarUrl,
          capturedCount,
          latestAnimalName: latestCapture?.species.name ?? null,
        };
      })
    );

    res.json(friends);
  } catch (err) {
    next(err);
  }
});

router.post('/', async (req, res, next) => {
  try {
    const { friendCode } = req.body;

    if (!friendCode) {
      return res.status(400).json({ error: 'Le champ "friendCode" est requis' });
    }

    const friendUser = await prisma.user.findUnique({ where: { friendCode } });
    if (!friendUser) {
      return res.status(404).json({ error: 'Aucun utilisateur avec ce code ami' });
    }

    if (friendUser.id === req.userId) {
      return res.status(400).json({ error: 'Tu ne peux pas t\'ajouter toi-même' });
    }

    const friendship = await prisma.friendship.upsert({
      where: { userId_friendId: { userId: req.userId, friendId: friendUser.id } },
      update: {},
      create: { userId: req.userId, friendId: friendUser.id },
    });

    const capturedCount = await prisma.capture.count({ where: { userId: friendUser.id } });

    res.status(201).json({
      id: friendUser.id,
      username: friendUser.username,
      friendCode: friendUser.friendCode,
      avatarUrl: friendUser.avatarUrl,
      capturedCount,
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
