import 'animal.dart';

/// Une page de résultats de la liste d'animaux (chargement par morceaux).
class AnimalPage {
  final List<Animal> animals;
  final int total;
  final bool hasMore;

  AnimalPage({required this.animals, required this.total, required this.hasMore});

  factory AnimalPage.fromJson(Map<String, dynamic> json) {
    final list = (json['animals'] as List<dynamic>).map((item) {
      final map = item as Map<String, dynamic>;
      return Animal.fromJson(
        map,
        captured: map['captured'] as bool? ?? false,
        userPhotoUrl: map['userPhotoUrl'] as String?,
      );
    }).toList();

    return AnimalPage(
      animals: list,
      total: json['total'] as int,
      hasMore: json['hasMore'] as bool,
    );
  }
}

class CategoryProgress {
  final int total;
  final int captured;

  const CategoryProgress({required this.total, required this.captured});
}

/// Compteurs d'un pays : alimente les onglets et la jauge du Bestiaire.
class CollectionSummary {
  final int total;
  final int captured;
  final Map<String, CategoryProgress> categories;

  /// Nombre d'animaux capturés qui ne font pas partie du catalogue du pays.
  final int offCatalog;

  CollectionSummary({
    required this.total,
    required this.captured,
    required this.categories,
    this.offCatalog = 0,
  });

  factory CollectionSummary.fromJson(Map<String, dynamic> json) {
    final raw = json['categories'] as Map<String, dynamic>;
    return CollectionSummary(
      total: json['total'] as int,
      captured: json['captured'] as int,
      offCatalog: json['offCatalog'] as int? ?? 0,
      categories: raw.map((key, value) {
        final v = value as Map<String, dynamic>;
        return MapEntry(
          key,
          CategoryProgress(total: v['total'] as int, captured: v['captured'] as int),
        );
      }),
    );
  }
}
