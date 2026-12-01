# Récap du projet — Pokédex Animaux (Animaldex)

> Fichier à redonner à Claude pour reprendre le travail. Dernière mise à jour : 2026-11-30.
> L'utilisateur parle français, travaille sous Windows / PowerShell. Répondre en français.

## Le projet
- Dépôt : https://github.com/GaspardBrisset/Animaldex (branche `main`, dernier commit poussé : `a1b6688`)
- Dossier local : `C:\Users\briss\Documents\Animaldex\pokedex-animaux`
- `mobile/` : app Flutter (testée dans Chrome avec `flutter run -d chrome`)
- `backend/` : API Node/Express + Prisma 5.22 + MySQL
- Données : iNaturalist (espèces, identification par photo)

## Environnement local
- Flutter : `C:\src\flutter` → dans chaque PowerShell : `$env:Path += ";C:\src\flutter\bin"`
- BDD : Laragon MySQL, base `animauxdex`, user root sans mot de passe
- Backend : `cd backend` puis `npm run dev` → http://localhost:3000
  - Si `npx prisma generate` échoue avec EPERM : arrêter tous les process node d'abord
- App : `cd mobile` puis `flutter run -d chrome`. `R` = hot restart, `q` puis relancer après un nouveau package.
- Compte de test : email `admin@admin.com` / pseudo `admin` / mot de passe `admin` (friendCode KQWHCJ)
- `backend/.env` est ignoré par git (JWT_SECRET, DATABASE_URL, INAT_*). `backend/src/data/` aussi (JSON d'animaux).

## Remettre les données sur une nouvelle machine
```powershell
cd backend
node scripts/fetch-animals.js FR 6753     # France
node scripts/fetch-animals.js BE 7008     # Belgique
npx prisma db push                        # ou importer prisma/schema.sql
node prisma/seed.js
```
(`fetch-animals.js <CC> <placeId> [capParCatégorie]` : 8 groupes iNat, `captive=false`, `quality_grade=research`, écrit `src/data/animals-<cc>.json`.)

## Ce qui est fait
- Catalogue par pays (table `SpeciesCountry`), France par défaut. FR et BE importés.
- Espèces sauvages uniquement (pas de lions de zoo en France).
- Bestiaire : onglets par catégorie, recherche (limitée aux animaux capturés), filtres Tous / Obtenus / Manquants, scroll infini paginé.
- Sélecteur de pays : France + les pays où on a déjà capturé une espèce du catalogue.
- Captures hors catalogue : l'espèce est créée à la volée (`Species.country = 'XX'`) et rangée dans l'onglet « Hors catalogue ».
- Connexion par email OU pseudo.
- Photo de profil modifiable (stockée en BLOB, `UserAvatar`), bio supprimée.
- Animaux non découverts très floutés ; style « jeu vidéo / Pokémon Home » (`mobile/lib/theme/app_theme.dart`).
- Photos de capture passées en octets (`Uint8List`) pour que ça marche sur le web.

### Ajouts du 2026-11-30 (aucun changement de schéma BDD : tout est calculé à la volée)
- **Rareté** (`backend/src/services/rarity.js`) : commun / peu commun / rare / légendaire selon le rang d'observations dans le pays (50 / 30 / 15 / 5 %). Diamants sur les cartes et la fiche ; les légendaires brillent en boucle.
- **Cartes style Pokémon Home** (`widgets/animal_card.dart`) : bandeau « N° », silhouette de catégorie dans un cercle pour les non découverts (plus de flou ni de cadenas), photo ronde pour les capturés.
- **XP, niveaux, titres** (`services/xp.js`) : 10 / 25 / 60 / 150 XP par capture selon la rareté, coût croissant (100, 150, 200…), titres de « Curieux » (niv. 1) à « Légende vivante » (niv. 30). Carte niveau sur Accueil, Profil et fiche d'un ami. `POST /captures` renvoie un bloc `reward` (+XP, montée de niveau, nouveau titre) affiché dans l'écran de révélation.
- **Fiche stats d'un ami** (`GET /api/stats/friend/:friendId`, `friend_stats_screen.dart`) : toi vs lui (total, catégories, raretés, pays) + accès à ses médailles.
- **Accueil** (`GET /api/home`, `home_screen.dart`) : niveau, série de jours (heure de Paris), quête du jour (sans récompense XP pour l'instant), dernière capture, activité des amis.
- **Succès** (`GET /api/home/achievements`, `achievements_screen.dart`) : 13 succès à paliers (étoiles).
- **Réglages** (`settings_screen.dart`) : changer le mot de passe (`PUT /api/profile/password`), déconnexion, suppression du compte (`DELETE /api/profile`, mot de passe requis), revoir le guide.
- **Onglet Amis séparé** (`friends_screen.dart`), **Historique** des captures par mois (`history_screen.dart`), **guide de bienvenue** au premier lancement (`onboarding_screen.dart`), états vides soignés.
- Navigation à 5 onglets : Accueil, Bestiaire (par défaut), Capturer, Amis, Profil. Pour démarrer sur l'Accueil : `_selectedIndex = _homeTab` dans `root_screen.dart`.
- **Langue des noms d'animaux** : choisie à l'inscription (liste déroulante) et modifiable dans Réglages > Préférences (fr, en, es, de, it, nl, pt ; l'interface reste en français). `User.language` (défaut `fr`) + table `SpeciesName` (cache des noms par langue, rempli à la demande depuis iNaturalist `locale=xx`, via `services/names.js`). Les listes, captures, accueil, amis, identification et la recherche utilisent la langue du joueur. Les descriptions Wikipédia restent en anglais.
  - **À faire sur la BDD** : `npx prisma db push` en local ; en prod (phpMyAdmin) : `ALTER TABLE `User` ADD COLUMN `language` VARCHAR(5) NOT NULL DEFAULT 'fr';` puis créer `SpeciesName` (voir `prisma/schema.sql`).
- Rien de tout cela n'a été exécuté dans Flutter par Claude (pas de SDK dans son environnement) : à tester avec `flutter run -d chrome`.

## Reste à faire / à vérifier
1. **Tester la prise de photo dans Chrome** après le correctif `MultipartFile is only supported where dart:io` (jamais confirmé par l'utilisateur).
2. **Identifiants iNaturalist** dans `backend/.env` : `INAT_CLIENT_ID`, `INAT_CLIENT_SECRET`, `INAT_USERNAME`, `INAT_PASSWORD` sont vides → l'identification par photo échouera tant qu'ils ne sont pas remplis.
3. ~~Noms d'espèces en anglais~~ : fait (branche `claude/langue-noms`), voir ci-dessus.
4. Ajouter d'autres pays (Suisse, Canada) via `fetch-animals.js` + seed.
5. Restyler les écrans restants (login, signup, caméra, profil « Moi », détail) dans le style jeu.
8. Idée gardée pour plus tard : **carte des captures** (lat/lng sur `Capture`, permission de localisation, `flutter_map`/OpenStreetMap, position arrondie, amis ne la voient pas par défaut).
9. Idées : bonus d'XP pour les quêtes (table à créer), classement entre amis, cris des animaux, notifications.
6. Catégorie `other` : pas de silhouette ni de libellé dédiés.
7. Lints `withOpacity` dépréciés (sans gravité).

## Règles de travail convenues
- Avant tout push/build : lister les changements, tester, attendre l'accord explicite de l'utilisateur.
- Les commits se terminent par `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`.
- Ne jamais commiter de secrets (`.env`).

## Architecture rapide
- Backend : `src/routes/` (`animals`, `auth`, `captures`, `countries`, `profile`, `avatars`, `stats`, `friends`, `medals`, `identify`, `home`), `src/services/` (`taxa.js` = création d'espèce hors catalogue, `medals.js`, `rarity.js`, `xp.js`, `profileStats.js`, `streak.js`, `achievements.js`), `prisma/` (`schema.prisma`, `schema.sql`, `seed.js`), `scripts/fetch-animals.js`.
- Modèle : `Species`, `SpeciesCountry` (espèce ↔ pays, avec nombre d'observations), `Capture` (photo BLOB, unique user+espèce), `User`, `Friendship`, `UserAvatar`.
- Mobile : `lib/screens/` (home, collection, camera, capture_reveal, animal_detail, friends, friend_stats, friend_medals, history, achievements, settings, onboarding, profile, login, signup, root), `lib/services/api_service.dart` (tous les appels API), `lib/models/`, `lib/widgets/`, `lib/theme/`, `lib/utils/country_names.dart`.
