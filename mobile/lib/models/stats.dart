class Country {
  final String code;
  final String name;

  Country({required this.code, required this.name});

  factory Country.fromJson(Map<String, dynamic> json) {
    return Country(code: json['code'] as String, name: json['name'] as String);
  }
}

class CountryStat {
  final String country;
  final int count;

  CountryStat({required this.country, required this.count});

  factory CountryStat.fromJson(Map<String, dynamic> json) {
    return CountryStat(country: json['country'] as String, count: json['count'] as int);
  }
}

class UserStats {
  final int totalCaptured;
  final List<CountryStat> byCountry;

  UserStats({required this.totalCaptured, required this.byCountry});

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      totalCaptured: json['totalCaptured'] as int,
      byCountry: (json['byCountry'] as List<dynamic>)
          .map((e) => CountryStat.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
