class Animal {
  final int id;
  final String name;
  final String scientificName;
  final String category;
  final String habitat;
  final String country;
  final String? photoUrl;
  final int observationsCount;
  final String? wikipediaUrl;
  final String? description;
  final bool captured;
  final String? userPhotoUrl;

  Animal({
    required this.id,
    required this.name,
    required this.scientificName,
    required this.category,
    required this.habitat,
    required this.country,
    this.photoUrl,
    required this.observationsCount,
    this.wikipediaUrl,
    this.description,
    this.captured = false,
    this.userPhotoUrl,
  });

  factory Animal.fromJson(Map<String, dynamic> json, {bool captured = false, String? userPhotoUrl}) {
    return Animal(
      id: json['id'] as int,
      name: json['name'] as String,
      scientificName: json['scientificName'] as String,
      category: json['category'] as String,
      habitat: json['habitat'] as String? ?? 'Inconnu',
      country: json['country'] as String,
      photoUrl: json['photoUrl'] as String?,
      observationsCount: json['observationsCount'] as int? ?? 0,
      wikipediaUrl: json['wikipediaUrl'] as String?,
      description: json['description'] as String?,
      captured: captured,
      userPhotoUrl: userPhotoUrl,
    );
  }

  Animal copyWith({bool? captured, String? userPhotoUrl}) {
    return Animal(
      id: id,
      name: name,
      scientificName: scientificName,
      category: category,
      habitat: habitat,
      country: country,
      photoUrl: photoUrl,
      observationsCount: observationsCount,
      wikipediaUrl: wikipediaUrl,
      description: description,
      captured: captured ?? this.captured,
      userPhotoUrl: userPhotoUrl ?? this.userPhotoUrl,
    );
  }
}

