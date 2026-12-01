const express = require('express');
const multer = require('multer');
const sharp = require('sharp');
const bcrypt = require('bcryptjs');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
const { isSupportedLanguage } = require('../services/names');
const router = express.Router();

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 8 * 1024 * 1024 }, // 8 Mo max avant redimensionnement
});

router.use(requireAuth);

function toPublicUser(user) {
  const { password, ...publicUser } = user;
  return publicUser;
}

router.get('/', async (req, res, next) => {
  try {
    const user = await prisma.user.findUnique({ where: { id: req.userId } });
    res.json(toPublicUser(user));
  } catch (err) {
    next(err);
  }
});

router.put('/', async (req, res, next) => {
  try {
    const { username, country, language } = req.body;

    if (language !== undefined && !isSupportedLanguage(language)) {
      return res.status(400).json({ error: 'Langue non prise en charge' });
    }

    const user = await prisma.user.update({
      where: { id: req.userId },
      data: {
        username: username ?? undefined,
        country: country ?? undefined,
        language: language ?? undefined,
      },
    });

    res.json(toPublicUser(user));
  } catch (err) {
    next(err);
  }
});

// Change le mot de passe (il faut fournir l'actuel).
router.put('/password', async (req, res, next) => {
  try {
    const { currentPassword, newPassword } = req.body;

    if (!currentPassword || !newPassword) {
      return res.status(400).json({ error: 'Mot de passe actuel et nouveau mot de passe requis' });
    }
    if (newPassword.length < 8) {
      return res.status(400).json({ error: 'Le nouveau mot de passe doit faire au moins 8 caractères' });
    }

    const user = await prisma.user.findUnique({ where: { id: req.userId } });
    if (!user || !(await bcrypt.compare(currentPassword, user.password))) {
      return res.status(401).json({ error: 'Mot de passe actuel incorrect' });
    }

    await prisma.user.update({
      where: { id: req.userId },
      data: { password: await bcrypt.hash(newPassword, 10) },
    });

    res.json({ ok: true });
  } catch (err) {
    next(err);
  }
});

// Supprime définitivement le compte et toutes ses données (captures, photos, amitiés, avatar).
router.delete('/', async (req, res, next) => {
  try {
    const { password } = req.body || {};

    const user = await prisma.user.findUnique({ where: { id: req.userId } });
    if (!user || !password || !(await bcrypt.compare(password, user.password))) {
      return res.status(401).json({ error: 'Mot de passe incorrect' });
    }

    // Pas de suppression en cascade sur Capture/Friendship dans le schéma : on les retire à la main.
    await prisma.$transaction([
      prisma.capture.deleteMany({ where: { userId: req.userId } }),
      prisma.friendship.deleteMany({ where: { OR: [{ userId: req.userId }, { friendId: req.userId }] } }),
      prisma.user.delete({ where: { id: req.userId } }), // l'avatar part en cascade
    ]);

    res.json({ ok: true });
  } catch (err) {
    next(err);
  }
});

// Change la photo de profil (multipart/form-data, champ "avatar").
// L'image est recadrée en carré 256x256 JPEG puis stockée en base.
router.post('/avatar', upload.single('avatar'), async (req, res, next) => {
  try {
    if (!req.file) {
      return res.status(400).json({ error: 'Le champ "avatar" est requis' });
    }

    let data;
    try {
      data = await sharp(req.file.buffer)
        .rotate() // respecte l'orientation EXIF des photos de téléphone
        .resize(256, 256, { fit: 'cover' })
        .jpeg({ quality: 82 })
        .toBuffer();
    } catch (_) {
      return res.status(400).json({ error: 'Image invalide ou format non supporté' });
    }

    await prisma.userAvatar.upsert({
      where: { userId: req.userId },
      update: { data, mimeType: 'image/jpeg' },
      create: { userId: req.userId, data, mimeType: 'image/jpeg' },
    });

    // URL absolue (Image.network en a besoin) + ?v= pour forcer le rafraîchissement du cache.
    const baseUrl = process.env.PUBLIC_BASE_URL || `${req.protocol}://${req.get('host')}`;
    const user = await prisma.user.update({
      where: { id: req.userId },
      data: { avatarUrl: `${baseUrl}/api/avatars/${req.userId}?v=${Date.now()}` },
    });

    res.json(toPublicUser(user));
  } catch (err) {
    next(err);
  }
});

module.exports = router;
