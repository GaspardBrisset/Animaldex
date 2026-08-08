const express = require('express');
const router = express.Router();

// TODO: remplacer par une vraie source de données (JSON dans data/ ou DB)
const countries = [
  { code: 'FR', name: 'France' },
  { code: 'BE', name: 'Belgique' },
  { code: 'CH', name: 'Suisse' },
  { code: 'CA', name: 'Canada' },
];

router.get('/', (req, res) => {
  res.json(countries);
});

module.exports = router;
