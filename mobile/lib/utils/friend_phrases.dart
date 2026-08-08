/// Génère une phrase amusante à propos de la dernière capture d'un ami,
/// avec plusieurs formulations qui varient selon l'animal (choix stable
/// grâce à un seed, pour ne pas changer à chaque rebuild).
final List<String Function(String username, String animal)> _templates = [
  (username, animal) => 'Mais voilà ! Un $animal !',
  (username, animal) => '$username a enfin trouvé un $animal !',
  (username, animal) => 'Incroyable, un $animal vient d\'être repéré par $username !',
  (username, animal) => 'Un $animal tout frais dans la collection de $username !',
  (username, animal) => 'Regardez ça, $username a chopé un $animal !',
];

String friendDiscoveryPhrase({
  required String username,
  required String? latestAnimalName,
  required int seed,
}) {
  if (latestAnimalName == null) {
    return 'Pas encore de découverte...';
  }

  final template = _templates[seed % _templates.length];
  return template(username, latestAnimalName);
}
