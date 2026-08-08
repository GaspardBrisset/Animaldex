# Pokédex Animaux

App mobile façon Pokédex, mais avec de vrais animaux. L'utilisateur choisit un pays,
prend une photo d'un animal rencontré et l'ajoute à sa collection avec sa fiche descriptive.

## Structure du projet

- `mobile/` — App Flutter (iOS, Android, desktop)
- `backend/` — API Node.js (liste des animaux par pays, gestion des captures)
- `docs/` — Notes techniques et décisions d'architecture

## Démarrage rapide

### Backend

```bash
cd backend
npm install
cp .env.example .env   # renseigner DATABASE_URL avec tes identifiants o2switch
```

**Créer les tables — deux méthodes possibles :**

- **Avec accès shell** (si ton hébergement le permet) :
  ```bash
  npx prisma migrate dev --name init
  ```
- **Sans accès shell** (mutualisé classique) : importe directement `prisma/schema.sql`
  via phpMyAdmin (cPanel o2switch > phpMyAdmin > onglet Importer), puis lance :
  ```bash
  npx prisma generate
  ```
  (juste pour générer le client Prisma, sans toucher à la base)

**Remplir le catalogue d'animaux :**
```bash
node scripts/fetch-animals.js FR 6753 100   # récupère les animaux depuis iNaturalist
npm run seed                                 # importe le JSON dans la base
npm run dev
```

### Explorer la base de données (optionnel)

```bash
npm run prisma:studio
```
Ouvre une interface web pour voir/éditer les tables directement.

### Mobile

```bash
cd mobile
flutter pub get
flutter run
```

## Variables d'environnement (backend)

Voir `backend/.env.example`.

## Roadmap

- [ ] Structure du repo et scaffolding
- [ ] Base de données des animaux par pays
- [ ] Écran caméra + capture
- [ ] Écran collection / fiche animal
- [ ] Sync des captures entre appareils
