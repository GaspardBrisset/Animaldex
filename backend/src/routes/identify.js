const express = require('express');
const multer = require('multer');
const sharp = require('sharp');
const { getValidJwt } = require('../services/inaturalistAuth');
const { getUserLocale, localizeNames } = require('../services/names');

const router = express.Router();
const upload = multer({ storage: multer.memoryStorage() });

const SCORE_IMAGE_URL = 'https://api.inaturalist.org/v1/computervision/score_image';

/**
 * POST /api/identify
 * Body: multipart/form-data avec un champ "photo", + lat/lng optionnels
 * pour améliorer la précision (les espèces varient selon la localisation).
 */
router.post('/', upload.single('photo'), async (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({ error: 'Aucune photo reçue (champ "photo" attendu)' });
    }

    // L'API iNaturalist attend une image 299x299 "squashée"
    const resizedBuffer = await sharp(req.file.buffer)
      .resize(299, 299, { fit: 'fill' })
      .jpeg()
      .toBuffer();

    const jwt = await getValidJwt();

    const formData = new FormData();
    formData.append('image', new Blob([resizedBuffer], { type: 'image/jpeg' }), 'photo.jpg');
    if (req.body.lat) formData.append('lat', req.body.lat);
    if (req.body.lng) formData.append('lng', req.body.lng);
    if (req.body.observed_on) formData.append('observed_on', req.body.observed_on);

    const response = await fetch(SCORE_IMAGE_URL, {
      method: 'POST',
      headers: { Authorization: jwt },
      body: formData,
    });

    if (!response.ok) {
      const errorText = await response.text();
      throw new Error(`Erreur API Vision iNaturalist (${response.status}): ${errorText}`);
    }

    const data = await response.json();

    // On simplifie la réponse pour l'app : top suggestions avec nom + score
    const suggestions = (data.results || []).slice(0, 5).map((r) => ({
      taxonId: r.taxon.id,
      name: r.taxon.preferred_common_name || r.taxon.name,
      scientificName: r.taxon.name,
      score: r.combined_score,
    }));

    // Noms dans la langue du joueur (les suggestions viennent d'iNaturalist en version par défaut).
    const localized = await localizeNames(
      suggestions.map((sg) => ({ ...sg, id: sg.taxonId })),
      await getUserLocale(req.userId)
    );

    res.json({ suggestions: localized.map(({ id, ...sg }) => sg) });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Échec de l\'identification', details: err.message });
  }
});

module.exports = router;
