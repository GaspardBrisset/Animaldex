const express = require('express');
const prisma = require('../db');
const requireAuth = require('../middleware/requireAuth');
const { computeProfileStats } = require('../services/profileStats');
const { computeStreak, dailyQuest, dayKey } = require('../services/streak');
const { computeAchievements } = require('../services/achievements');
const { getUserLocale, localizeNames } = require('../services/names');

const router = express.Router();
router.use(requireAuth);

async function loadCaptureMeta(userId) {
  const captures = await prisma.capture.findMany({
    where: { userId },
    select: { capturedAt: true, species: { select: { category: true } } },
    orderBy: { capturedAt: 'desc' },
  });
  return captures;
}

// Écran d'accueil : niveau, série, quête du jour, dernière capture, activité des amis.
router.get('/', async (req, res, next) => {
  try {
    const [stats, captures, lastCapture, friendships] = await Promise.all([
      computeProfileStats(req.userId),
      loadCaptureMeta(req.userId),
      prisma.capture.findFirst({
        where: { userId: req.userId },
        orderBy: { capturedAt: 'desc' },
        select: {
          capturedAt: true,
          species: { select: { id: true, name: true, category: true, photoUrl: true } },
        },
      }),
      prisma.friendship.findMany({ where: { userId: req.userId }, include: { friend: true } }),
    ]);

    const streak = computeStreak(captures.map((c) => c.capturedAt));
    const today = dayKey(new Date());
    const todays = captures
      .filter((c) => dayKey(c.capturedAt) === today)
      .map((c) => ({ category: c.species.category }));

    const friendActivity = (
      await Promise.all(
        friendships.map(async (f) => {
          const latest = await prisma.capture.findFirst({
            where: { userId: f.friendId },
            orderBy: { capturedAt: 'desc' },
            select: { capturedAt: true, species: { select: { id: true, name: true } } },
          });
          return latest
            ? {
                id: f.friend.id,
                username: f.friend.username,
                avatarUrl: f.friend.avatarUrl,
                speciesId: latest.species.id,
                animalName: latest.species.name,
                capturedAt: latest.capturedAt,
              }
            : null;
        })
      )
    )
      .filter(Boolean)
      .sort((a, b) => b.capturedAt - a.capturedAt)
      .slice(0, 3);

    // Noms d'animaux dans la langue du joueur.
    const locale = await getUserLocale(req.userId);
    const localizedFriends = await localizeNames(
      friendActivity.map((f) => ({ id: f.speciesId, name: f.animalName })),
      locale
    );
    friendActivity.forEach((f, i) => {
      f.animalName = localizedFriends[i].name;
      delete f.speciesId;
    });
    const [lastLocalized] = lastCapture ? await localizeNames([lastCapture.species], locale) : [null];

    res.json({
      progress: stats.progress,
      totalCaptured: stats.totalCaptured,
      streak,
      quest: dailyQuest(req.userId, todays),
      lastCapture: lastCapture
        ? {
            animalId: lastCapture.species.id,
            name: lastLocalized.name,
            category: lastCapture.species.category,
            photoUrl: lastCapture.species.photoUrl,
            capturedAt: lastCapture.capturedAt,
          }
        : null,
      friendActivity,
    });
  } catch (err) {
    next(err);
  }
});

// Page "Succès".
router.get('/achievements', async (req, res, next) => {
  try {
    const [stats, captures] = await Promise.all([computeProfileStats(req.userId), loadCaptureMeta(req.userId)]);
    const streak = computeStreak(captures.map((c) => c.capturedAt));
    const achievements = computeAchievements(stats, streak);

    res.json({
      achievements,
      unlocked: achievements.reduce((n, a) => n + a.tierReached, 0),
      total: achievements.reduce((n, a) => n + a.tierCount, 0),
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
