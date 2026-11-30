require('dotenv').config();
const express = require('express');
const cors = require('cors');

const animalsRoutes = require('./routes/animals');
const capturesRoutes = require('./routes/captures');
const countriesRoutes = require('./routes/countries');
const identifyRoutes = require('./routes/identify');
const profileRoutes = require('./routes/profile');
const friendsRoutes = require('./routes/friends');
const authRoutes = require('./routes/auth');
const statsRoutes = require('./routes/stats');
const medalsRoutes = require('./routes/medals');
const usersRoutes = require('./routes/users');
const avatarsRoutes = require('./routes/avatars');
const homeRoutes = require('./routes/home');

const app = express();
app.use(cors());
app.use(express.json());

app.use('/api/auth', authRoutes);
app.use('/api/animals', animalsRoutes);
app.use('/api/captures', capturesRoutes);
app.use('/api/countries', countriesRoutes);
app.use('/api/identify', identifyRoutes);
app.use('/api/profile', profileRoutes);
app.use('/api/friends', friendsRoutes);
app.use('/api/stats', statsRoutes);
app.use('/api/medals', medalsRoutes);
app.use('/api/users', usersRoutes);
app.use('/api/home', homeRoutes);
app.use('/api/avatars', avatarsRoutes);

app.get('/', (req, res) => {
  res.json({ status: 'ok', message: 'Pokédex Animaux API' });
});

// Gestion d'erreurs centralisée (Prisma inclus)
app.use((err, req, res, next) => {
  console.error(err);
  res.status(500).json({ error: 'Erreur serveur', details: err.message });
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`Serveur lancé sur le port ${PORT}`);
});
