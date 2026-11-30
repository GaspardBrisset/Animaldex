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

/// Niveau, XP et titre du joueur.
class PlayerProgress {
  final int xp;
  final int level;
  final String title;
  final int xpIntoLevel;
  final int xpForNextLevel;
  final String? nextTitle;
  final int? nextTitleLevel;

  PlayerProgress({
    required this.xp,
    required this.level,
    required this.title,
    required this.xpIntoLevel,
    required this.xpForNextLevel,
    this.nextTitle,
    this.nextTitleLevel,
  });

  double get ratio => xpForNextLevel == 0 ? 0 : xpIntoLevel / xpForNextLevel;

  factory PlayerProgress.fromJson(Map<String, dynamic> json) {
    final next = json['nextTitle'] as Map<String, dynamic>?;
    return PlayerProgress(
      xp: json['xp'] as int,
      level: json['level'] as int,
      title: json['title'] as String,
      xpIntoLevel: json['xpIntoLevel'] as int,
      xpForNextLevel: json['xpForNextLevel'] as int,
      nextTitle: next?['title'] as String?,
      nextTitleLevel: next?['level'] as int?,
    );
  }
}

class UserStats {
  final int totalCaptured;
  final List<CountryStat> byCountry;
  final PlayerProgress? progress;

  UserStats({required this.totalCaptured, required this.byCountry, this.progress});

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      totalCaptured: json['totalCaptured'] as int,
      byCountry: (json['byCountry'] as List<dynamic>)
          .map((e) => CountryStat.fromJson(e as Map<String, dynamic>))
          .toList(),
      progress: json['progress'] == null
          ? null
          : PlayerProgress.fromJson(json['progress'] as Map<String, dynamic>),
    );
  }
}

class CountryProgress {
  final String country;
  final int captured;
  final int total;

  CountryProgress({required this.country, required this.captured, required this.total});

  double get ratio => total == 0 ? 0 : captured / total;

  factory CountryProgress.fromJson(Map<String, dynamic> json) => CountryProgress(
        country: json['country'] as String,
        captured: json['captured'] as int,
        total: json['total'] as int,
      );
}

/// Statistiques détaillées d'un joueur (fiche "toi vs ami").
class ProfileStats {
  final int totalCaptured;
  final int offCatalog;
  final Map<String, int> byCategory;
  final Map<String, int> byRarity;
  final List<CountryProgress> byCountry;
  final PlayerProgress progress;

  ProfileStats({
    required this.totalCaptured,
    required this.offCatalog,
    required this.byCategory,
    required this.byRarity,
    required this.byCountry,
    required this.progress,
  });

  factory ProfileStats.fromJson(Map<String, dynamic> json) {
    Map<String, int> toMap(dynamic raw) => {
          for (final e in (raw as Map<String, dynamic>).entries) e.key: (e.value as num).toInt(),
        };
    return ProfileStats(
      totalCaptured: json['totalCaptured'] as int,
      offCatalog: json['offCatalog'] as int? ?? 0,
      byCategory: toMap(json['byCategory']),
      byRarity: toMap(json['byRarity']),
      byCountry: (json['byCountry'] as List<dynamic>)
          .map((e) => CountryProgress.fromJson(e as Map<String, dynamic>))
          .toList(),
      progress: PlayerProgress.fromJson(json['progress'] as Map<String, dynamic>),
    );
  }
}

class FriendComparison {
  final String friendUsername;
  final ProfileStats me;
  final ProfileStats friend;

  FriendComparison({required this.friendUsername, required this.me, required this.friend});

  factory FriendComparison.fromJson(Map<String, dynamic> json) => FriendComparison(
        friendUsername: json['friendUsername'] as String,
        me: ProfileStats.fromJson(json['me'] as Map<String, dynamic>),
        friend: ProfileStats.fromJson(json['friend'] as Map<String, dynamic>),
      );
}

/// Récompense d'une capture : XP gagnée, montée de niveau, nouveau titre.
class CaptureReward {
  final String rarity;
  final int xpGained;
  final int levelBefore;
  final int level;
  final bool leveledUp;
  final String title;
  final String? newTitle;

  CaptureReward({
    required this.rarity,
    required this.xpGained,
    required this.levelBefore,
    required this.level,
    required this.leveledUp,
    required this.title,
    this.newTitle,
  });

  factory CaptureReward.fromJson(Map<String, dynamic> json) => CaptureReward(
        rarity: json['rarity'] as String? ?? 'common',
        xpGained: json['xpGained'] as int? ?? 0,
        levelBefore: json['levelBefore'] as int? ?? 1,
        level: json['level'] as int? ?? 1,
        leveledUp: json['leveledUp'] as bool? ?? false,
        title: json['title'] as String? ?? '',
        newTitle: json['newTitle'] as String?,
      );
}
