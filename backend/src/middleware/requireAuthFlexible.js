const jwt = require('jsonwebtoken');

/**
 * Comme requireAuth, mais accepte aussi le token en query param (?token=...).
 * Nécessaire pour les balises <img>/Image.network qui ne peuvent pas
 * toujours envoyer un header Authorization personnalisé.
 */
function requireAuthFlexible(req, res, next) {
  const authHeader = req.headers.authorization;
  const token = authHeader?.startsWith('Bearer ')
    ? authHeader.slice('Bearer '.length)
    : req.query.token;

  if (!token) {
    return res.status(401).json({ error: 'Authentification requise' });
  }

  try {
    const payload = jwt.verify(token, process.env.JWT_SECRET);
    req.userId = payload.userId;
    next();
  } catch (err) {
    return res.status(401).json({ error: 'Token invalide ou expiré' });
  }
}

module.exports = requireAuthFlexible;
