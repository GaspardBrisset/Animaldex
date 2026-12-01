const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const prisma = require('../db');
const { isSupportedLanguage, DEFAULT_LANGUAGE } = require('../services/names');

const router = express.Router();

function generateFriendCode() {
  return Math.random().toString(36).slice(2, 8).toUpperCase();
}

function generateToken(user) {
  return jwt.sign({ userId: user.id }, process.env.JWT_SECRET, { expiresIn: '30d' });
}

function toPublicUser(user) {
  const { password, ...publicUser } = user;
  return publicUser;
}

router.post('/register', async (req, res, next) => {
  try {
    const { email, password, username, language } = req.body;

    if (!email || !password || !username) {
      return res.status(400).json({ error: 'email, password et username sont requis' });
    }

    if (password.length < 8) {
      return res.status(400).json({ error: 'Le mot de passe doit faire au moins 8 caractères' });
    }

    const existing = await prisma.user.findUnique({ where: { email } });
    if (existing) {
      return res.status(409).json({ error: 'Un compte existe déjà avec cet email' });
    }

    const hashedPassword = await bcrypt.hash(password, 10);

    const user = await prisma.user.create({
      data: {
        email,
        password: hashedPassword,
        username,
        language: isSupportedLanguage(language) ? language : DEFAULT_LANGUAGE,
        friendCode: generateFriendCode(),
      },
    });

    const token = generateToken(user);
    res.status(201).json({ token, user: toPublicUser(user) });
  } catch (err) {
    next(err);
  }
});

router.post('/login', async (req, res, next) => {
  try {
    // `identifier` = email ou pseudo ; `email` reste accepté pour compatibilité.
    const identifier = req.body.identifier || req.body.email;
    const { password } = req.body;

    if (!identifier || !password) {
      return res.status(400).json({ error: 'identifiant et mot de passe requis' });
    }

    // Le pseudo n'est pas unique en base : on teste le mot de passe sur chaque candidat.
    const candidates = await prisma.user.findMany({
      where: { OR: [{ email: identifier }, { username: identifier }] },
    });

    let user = null;
    for (const candidate of candidates) {
      if (await bcrypt.compare(password, candidate.password)) {
        user = candidate;
        break;
      }
    }

    if (!user) {
      return res.status(401).json({ error: 'Identifiant ou mot de passe incorrect' });
    }

    const token = generateToken(user);
    res.json({ token, user: toPublicUser(user) });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
