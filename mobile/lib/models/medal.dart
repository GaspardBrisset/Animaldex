class Medal {
  final String country;
  final int totalSpecies;
  final int capturedCount;
  final double percentage;
  final String? tier; // 'bronze', 'silver', 'gold', 'platinum', ou null

  Medal({
    required this.country,
    required this.totalSpecies,
    required this.capturedCount,
    required this.percentage,
    required this.tier,
  });

  factory Medal.fromJson(Map<String, dynamic> json) {
    return Medal(
      country: json['country'] as String,
      totalSpecies: json['totalSpecies'] as int,
      capturedCount: json['capturedCount'] as int,
      percentage: (json['percentage'] as num).toDouble(),
      tier: json['tier'] as String?,
    );
  }
}
