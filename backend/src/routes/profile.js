const express = require('express');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
const router = express.Router();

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
    const { username, bio, avatarUrl, country } = req.body;

    const user = await prisma.user.update({
      where: { id: req.userId },
      data: {
        username: username ?? undefined,
        bio: bio ?? undefined,
        avatarUrl: avatarUrl ?? undefined,
        country: country ?? undefined,
      },
    });

    res.json(toPublicUser(user));
  } catch (err) {
    next(err);
  }
});

module.exports = router;
