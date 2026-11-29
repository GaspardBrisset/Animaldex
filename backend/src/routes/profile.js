const express = require('express');
const multer = require('multer');
const sharp = require('sharp');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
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
    const { username, country } = req.body;

    const user = await prisma.user.update({
      where: { id: req.userId },
      data: {
        username: username ?? undefined,
        country: country ?? undefined,
      },
    });

    res.json(toPublicUser(user));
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
