/// Langues proposées pour les noms d'animaux (code iNaturalist -> libellé).
/// L'interface de l'app reste en français ; seule la langue des noms change.
const Map<String, String> kLanguages = {
  'fr': 'Français',
  'en': 'English',
  'es': 'Español',
  'de': 'Deutsch',
  'it': 'Italiano',
  'nl': 'Nederlands',
  'pt': 'Português',
};

const String kDefaultLanguage = 'fr';

String languageLabel(String code) => kLanguages[code] ?? code;
