# Architecture

## Vue d'ensemble

- **mobile/** : app Flutter (iOS, Android, desktop) — capture photo, collection, fiches animaux
- **backend/** : API Node.js/Express — sert les données animaux/pays, gère les captures utilisateur

## Flux principal

1. L'utilisateur choisit un pays dans l'app
2. Le backend renvoie la liste des animaux prédéfinis pour ce pays
3. L'utilisateur prend une photo → sélectionne l'animal correspondant dans la liste
4. La capture (photo + animalId + date) est envoyée au backend et sauvegardée
5. L'app affiche la fiche de l'animal (description, capturé ou non)

## Décisions à prendre plus tard

- Vraie authentification (déjà en place via JWT — reste à gérer l'expiration côté app)
- Reconnaissance automatique d'espèce (déjà en place via l'API Vision iNaturalist, à affiner)
- Photos utilisateur stockées en BLOB MySQL (`Capture.photoData`) — à surveiller : la taille de la base grossit vite avec beaucoup d'utilisateurs actifs. Migration possible vers un stockage fichier/cloud si besoin plus tard, sans changer l'API côté app (juste la route `/api/captures/:id/photo`).

## Base de données (MySQL via Prisma, hébergée sur o2switch)

Tables (`backend/prisma/schema.prisma`, ou `backend/prisma/schema.sql` en version SQL brute) :
- `Species` — catalogue des animaux par pays (alimenté depuis iNaturalist)
- `User` — profil utilisateur
- `Capture` — lien utilisateur ↔ espèce capturée (avec photo perso)
- `Friendship` — relations d'amitié entre utilisateurs

Pour ajouter une table :
- Avec Prisma : éditer `schema.prisma`, puis `npx prisma migrate dev --name nom_de_la_migration`
- Sans accès shell distant : ajouter le `CREATE TABLE` correspondant dans `schema.sql` et l'importer via phpMyAdmin, puis mettre à jour `schema.prisma` en conséquence et relancer `npx prisma generate`
