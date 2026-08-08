const express = require('express');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');

const router = express.Router();

router.use(requireAuth);

// Recherche un utilisateur par son code ami, sans créer de relation d'amitié.
router.get('/search', async (req, res, next) => {
  try {
    const { code } = req.query;

    if (!code) {
      return res.status(400).json({ error: 'Le paramètre "code" est requis' });
    }

    const user = await prisma.user.findUnique({
      where: { friendCode: code.toUpperCase() },
      select: { id: true, username: true, avatarUrl: true, friendCode: true },
    });

    if (!user) {
      return res.status(404).json({ error: 'Aucun utilisateur avec ce code' });
    }

    if (user.id === req.userId) {
      return res.status(400).json({ error: 'C\'est ton propre code !' });
    }

    // Indique si c'est déjà un ami, pour adapter le bouton côté app
    const existingFriendship = await prisma.friendship.findUnique({
      where: { userId_friendId: { userId: req.userId, friendId: user.id } },
    });

    res.json({ ...user, alreadyFriend: Boolean(existingFriendship) });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
