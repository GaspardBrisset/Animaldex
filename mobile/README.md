# Mobile (Flutter)

Le `pubspec.yaml` et le code de base sont déjà présents (`lib/`). Il manque juste les
fichiers de plateforme générés par Flutter (android/, ios/, etc.).

## Première installation

```bash
cd mobile
flutter create . --project-name pokedex_animaux   # génère android/, ios/, etc. sans écraser lib/
flutter pub get
flutter run
```

## Structure actuelle

- `lib/main.dart` — point d'entrée, thème sombre
- `lib/models/animal.dart` — modèle de données
- `lib/services/api_service.dart` — appels au backend (adapter `baseUrl` selon l'environnement)
- `lib/screens/collection_screen.dart` — grille façon Pokédex
- `lib/screens/animal_detail_screen.dart` — fiche détail avec transition Hero
- `lib/widgets/animal_card.dart` — carte animal (silhouette si non capturé, photo sinon)
- `lib/utils/category_silhouettes.dart` — mapping catégorie → silhouette
- `assets/silhouettes/` — silhouettes SVG par catégorie

## À faire ensuite

- Connexion réelle capture → backend → mise à jour de l'état "capturé" (déjà fait)
- Sélecteur de pays (déjà fait)

## Permissions caméra (à ajouter après `flutter create .`)

`flutter create .` ne déclare pas automatiquement les permissions caméra. À ajouter manuellement :

**Android** (`android/app/src/main/AndroidManifest.xml`, avant `<application>`) :
```xml
<uses-permission android:name="android.permission.CAMERA" />
```

**iOS** (`ios/Runner/Info.plist`, dans le dictionnaire principal) :
```xml
<key>NSCameraUsageDescription</key>
<string>Cette app a besoin de la caméra pour identifier les animaux que tu rencontres.</string>
```

Sans ça, la demande de permission (gérée dans `camera_screen.dart` via `permission_handler`) échouera silencieusement sur certains appareils.
