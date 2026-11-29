/// Noms d'affichage des pays (le backend renvoie des codes : FR, BE...).
const Map<String, String> countryNames = {
  'FR': 'France',
  'BE': 'Belgique',
  'CH': 'Suisse',
  'CA': 'Canada',
};

String countryName(String code) => countryNames[code] ?? code;
