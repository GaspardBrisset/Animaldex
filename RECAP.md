# Récap du projet — Pokédex Animaux (Animaldex)

> Fichier à redonner à Claude pour reprendre le travail. Dernière mise à jour : 2026-11-29.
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

## Reste à faire / à vérifier
1. **Tester la prise de photo dans Chrome** après le correctif `MultipartFile is only supported where dart:io` (jamais confirmé par l'utilisateur).
2. **Identifiants iNaturalist** dans `backend/.env` : `INAT_CLIENT_ID`, `INAT_CLIENT_SECRET`, `INAT_USERNAME`, `INAT_PASSWORD` sont vides → l'identification par photo échouera tant qu'ils ne sont pas remplis.
3. Noms d'espèces en anglais (iNaturalist) : possible d'utiliser `locale=fr`.
4. Ajouter d'autres pays (Suisse, Canada) via `fetch-animals.js` + seed.
5. Restyler les écrans restants (login, caméra, profil, détail).
6. Catégorie `other` : pas de silhouette ni de libellé dédiés.
7. Lints `withOpacity` dépréciés (sans gravité).

## Règles de travail convenues
- Avant tout push/build : lister les changements, tester, attendre l'accord explicite de l'utilisateur.
- Les commits se terminent par `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`.
- Ne jamais commiter de secrets (`.env`).

## Architecture rapide
- Backend : `src/routes/` (`animals`, `auth`, `captures`, `countries`, `profile`, `avatars`, `stats`, `friends`, `medals`, `identify`), `src/services/` (`taxa.js` = création d'espèce hors catalogue, `medals.js`), `prisma/` (`schema.prisma`, `schema.sql`, `seed.js`), `scripts/fetch-animals.js`.
- Modèle : `Species`, `SpeciesCountry` (espèce ↔ pays, avec nombre d'observations), `Capture` (photo BLOB, unique user+espèce), `User`, `Friendship`, `UserAvatar`.
- Mobile : `lib/screens/` (collection, camera, capture_reveal, animal_detail, profile, login, root), `lib/services/api_service.dart` (tous les appels API), `lib/models/`, `lib/widgets/`, `lib/theme/`, `lib/utils/country_names.dart`.
