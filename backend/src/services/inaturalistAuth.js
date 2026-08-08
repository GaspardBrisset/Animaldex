/**
 * Gère l'authentification auprès d'iNaturalist pour l'API Computer Vision.
 *
 * Le token JWT expire toutes les 24h. Ce module le garde en mémoire côté
 * serveur et le régénère automatiquement quand il est expiré ou absent.
 * Un seul token est utilisé pour TOUTE l'application (pas un par utilisateur).
 *
 * Variables d'environnement nécessaires (voir .env.example) :
 *   INAT_CLIENT_ID, INAT_CLIENT_SECRET, INAT_USERNAME, INAT_PASSWORD
 */

const OAUTH_TOKEN_URL = 'https://www.inaturalist.org/oauth/token';
const JWT_URL = 'https://www.inaturalist.org/users/api_token';

let cachedJwt = null;
let jwtExpiresAt = 0; // timestamp en ms

async function getOAuthAccessToken() {
  const response = await fetch(OAUTH_TOKEN_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      client_id: process.env.INAT_CLIENT_ID,
      client_secret: process.env.INAT_CLIENT_SECRET,
      grant_type: 'password',
      username: process.env.INAT_USERNAME,
      password: process.env.INAT_PASSWORD,
    }),
  });

  if (!response.ok) {
    throw new Error(`Échec de l'authentification OAuth iNaturalist: ${response.status}`);
  }

  const data = await response.json();
  return data.access_token;
}

async function fetchNewJwt() {
  const accessToken = await getOAuthAccessToken();

  const response = await fetch(JWT_URL, {
    headers: { Authorization: `Bearer ${accessToken}` },
  });

  if (!response.ok) {
    throw new Error(`Échec de récupération du JWT iNaturalist: ${response.status}`);
  }

  const data = await response.json();
  return data.api_token;
}

/**
 * Retourne un JWT valide, en le régénérant si besoin.
 * On le renouvelle 1h avant expiration réelle par sécurité.
 */
async function getValidJwt() {
  const now = Date.now();

  if (cachedJwt && now < jwtExpiresAt) {
    return cachedJwt;
  }

  cachedJwt = await fetchNewJwt();
  jwtExpiresAt = now + 23 * 60 * 60 * 1000; // renouvellement anticipé (23h)

  return cachedJwt;
}

module.exports = { getValidJwt };
