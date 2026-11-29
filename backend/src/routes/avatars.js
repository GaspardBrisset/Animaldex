const express = require('express');
const prisma = require('../db');

const router = express.Router();

// Sert la photo de profil d'un utilisateur. Volontairement publique : elle est
// affichée via Image.network (sans en-tête d'auth) dans les listes d'amis, etc.
router.get('/:userId', async (req, res, next) => {
  try {
    const avatar = await prisma.userAvatar.findUnique({
      where: { userId: Number(req.params.userId) },
    });

    if (!avatar) {
      return res.status(404).json({ error: 'Avatar introuvable' });
    }

    res.set('Content-Type', avatar.mimeType);
    // L'URL change à chaque mise à jour (?v=...), donc cache long sans risque.
    res.set('Cache-Control', 'public, max-age=86400');
    res.send(avatar.data);
  } catch (err) {
    next(err);
  }
});

module.exports = router;
