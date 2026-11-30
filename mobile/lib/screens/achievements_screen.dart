import 'package:flutter/material.dart';
import '../models/home.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

/// Page des succès : chaque succès a des paliers (étoiles) et une barre vers le suivant.
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  late Future<AchievementsData> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService().fetchAchievements();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GameBackground(
        child: SafeArea(
          child: FutureBuilder<AchievementsData>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text('Erreur : ${snapshot.error}', style: const TextStyle(color: Colors.redAccent)),
                );
              }
              final data = snapshot.data!;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                      ),
                      Expanded(child: Text('Succès', style: gameHeading(size: 28))),
                      Text('${data.unlocked} / ${data.total}', style: gameHeading(size: 16, color: kGold)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: data.total == 0 ? 0 : data.unlocked / data.total,
                        minHeight: 8,
                        backgroundColor: Colors.white10,
                        valueColor: const AlwaysStoppedAnimation(kGold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final a in data.achievements) _AchievementTile(achievement: a),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

IconData _iconFor(String key) {
  switch (key) {
    case 'collection':
      return Icons.collections_bookmark_rounded;
    case 'legendary':
      return Icons.diamond_rounded;
    case 'rare':
      return Icons.visibility_rounded;
    case 'globe':
      return Icons.public_rounded;
    case 'streak':
      return Icons.local_fire_department_rounded;
    case 'level':
      return Icons.trending_up_rounded;
    default:
      return categoryIcon(key); // bird, mammal, reptile...
  }
}

class _AchievementTile extends StatelessWidget {
  final Achievement achievement;
  const _AchievementTile({required this.achievement});

  @override
  Widget build(BuildContext context) {
    final a = achievement;
    final started = a.tierReached > 0;
    final complete = a.nextTarget == null;
    final color = complete ? kGold : (started ? kAccent : Colors.white38);

    // Barre : progression entre le palier précédent et le suivant.
    final previous = a.tierReached == 0 ? 0 : a.tiers[a.tierReached - 1];
    final next = a.nextTarget ?? a.tiers.last;
    final ratio = complete ? 1.0 : ((a.value - previous) / (next - previous)).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: complete ? kGold : kSurfaceBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.15),
              border: Border.all(color: color, width: 2),
            ),
            child: Icon(_iconFor(a.icon), color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(a.title,
                          style: gameHeading(size: 15, color: started ? Colors.white : Colors.white60)),
                    ),
                    for (var i = 0; i < a.tierCount; i++)
                      Icon(
                        i < a.tierReached ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 15,
                        color: i < a.tierReached ? kGold : Colors.white24,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  complete
                      ? '${a.description} : ${a.value} — terminé !'
                      : '${a.description} : ${a.value} / ${a.nextTarget}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6,
                    backgroundColor: Colors.white10,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
