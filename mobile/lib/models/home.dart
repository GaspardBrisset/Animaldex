import 'animal.dart';
import 'stats.dart';

class DailyQuest {
  final String label;
  final String? category;
  final int target;
  final int progress;
  final bool done;

  DailyQuest({
    required this.label,
    this.category,
    required this.target,
    required this.progress,
    required this.done,
  });

  factory DailyQuest.fromJson(Map<String, dynamic> json) => DailyQuest(
        label: json['label'] as String,
        category: json['category'] as String?,
        target: json['target'] as int,
        progress: json['progress'] as int,
        done: json['done'] as bool,
      );
}

class Streak {
  final int current;
  final int best;
  final bool capturedToday;

  Streak({required this.current, required this.best, required this.capturedToday});

  factory Streak.fromJson(Map<String, dynamic> json) => Streak(
        current: json['current'] as int,
        best: json['best'] as int,
        capturedToday: json['capturedToday'] as bool,
      );
}

class LastCapture {
  final int animalId;
  final String name;
  final String category;
  final String? photoUrl;
  final DateTime capturedAt;

  LastCapture({
    required this.animalId,
    required this.name,
    required this.category,
    this.photoUrl,
    required this.capturedAt,
  });

  factory LastCapture.fromJson(Map<String, dynamic> json) => LastCapture(
        animalId: json['animalId'] as int,
        name: json['name'] as String,
        category: json['category'] as String,
        photoUrl: json['photoUrl'] as String?,
        capturedAt: DateTime.parse(json['capturedAt'] as String).toLocal(),
      );
}

class FriendActivity {
  final int id;
  final String username;
  final String? avatarUrl;
  final String animalName;

  FriendActivity({required this.id, required this.username, this.avatarUrl, required this.animalName});

  factory FriendActivity.fromJson(Map<String, dynamic> json) => FriendActivity(
        id: json['id'] as int,
        username: json['username'] as String,
        avatarUrl: json['avatarUrl'] as String?,
        animalName: json['animalName'] as String,
      );
}

class HomeData {
  final PlayerProgress progress;
  final int totalCaptured;
  final Streak streak;
  final DailyQuest quest;
  final LastCapture? lastCapture;
  final List<FriendActivity> friendActivity;

  HomeData({
    required this.progress,
    required this.totalCaptured,
    required this.streak,
    required this.quest,
    this.lastCapture,
    required this.friendActivity,
  });

  factory HomeData.fromJson(Map<String, dynamic> json) => HomeData(
        progress: PlayerProgress.fromJson(json['progress'] as Map<String, dynamic>),
        totalCaptured: json['totalCaptured'] as int,
        streak: Streak.fromJson(json['streak'] as Map<String, dynamic>),
        quest: DailyQuest.fromJson(json['quest'] as Map<String, dynamic>),
        lastCapture: json['lastCapture'] == null
            ? null
            : LastCapture.fromJson(json['lastCapture'] as Map<String, dynamic>),
        friendActivity: (json['friendActivity'] as List<dynamic>)
            .map((e) => FriendActivity.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Achievement {
  final String id;
  final String title;
  final String description;
  final String icon;
  final List<int> tiers;
  final int value;
  final int tierReached;
  final int tierCount;
  final int? nextTarget;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.tiers,
    required this.value,
    required this.tierReached,
    required this.tierCount,
    this.nextTarget,
  });

  factory Achievement.fromJson(Map<String, dynamic> json) => Achievement(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        icon: json['icon'] as String,
        tiers: (json['tiers'] as List<dynamic>).map((e) => e as int).toList(),
        value: json['value'] as int,
        tierReached: json['tierReached'] as int,
        tierCount: json['tierCount'] as int,
        nextTarget: json['nextTarget'] as int?,
      );
}

class AchievementsData {
  final List<Achievement> achievements;
  final int unlocked;
  final int total;

  AchievementsData({required this.achievements, required this.unlocked, required this.total});

  factory AchievementsData.fromJson(Map<String, dynamic> json) => AchievementsData(
        achievements: (json['achievements'] as List<dynamic>)
            .map((e) => Achievement.fromJson(e as Map<String, dynamic>))
            .toList(),
        unlocked: json['unlocked'] as int,
        total: json['total'] as int,
      );
}

/// Une ligne de l'historique : l'animal capturé + la date.
class HistoryEntry {
  final Animal animal;
  final DateTime capturedAt;

  HistoryEntry({required this.animal, required this.capturedAt});
}
