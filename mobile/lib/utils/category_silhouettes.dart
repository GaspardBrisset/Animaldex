/// Associe chaque catégorie d'animal à sa silhouette par défaut,
/// affichée tant que l'animal n'a pas été capturé par l'utilisateur.
const Map<String, String> categorySilhouettes = {
  'mammal': 'assets/silhouettes/mammal.svg',
  'bird': 'assets/silhouettes/bird.svg',
  'reptile': 'assets/silhouettes/reptile.svg',
  'amphibian': 'assets/silhouettes/amphibian.svg',
  'fish': 'assets/silhouettes/fish.svg',
  'insect': 'assets/silhouettes/insect.svg',
  'arachnid': 'assets/silhouettes/arachnid.svg',
  'mollusk': 'assets/silhouettes/mollusk.svg',
};

String silhouetteForCategory(String category) {
  return categorySilhouettes[category] ?? categorySilhouettes['mammal']!;
}
