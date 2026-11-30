import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/home.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/page_transitions.dart';
import '../widgets/level_card.dart';
import 'achievements_screen.dart';
import 'history_screen.dart';

/// Accueil : niveau, série, quête du jour, dernière capture, activité des amis.
class HomeScreen extends StatefulWidget {
  final VoidCallback onGoCapture;
  final VoidCallback onGoBestiary;

  /// Incrémenté à chaque retour sur l'onglet pour recharger les données.
  final int refreshToken;

  const HomeScreen({
    super.key,
    required this.onGoCapture,
    required this.onGoBestiary,
    this.refreshToken = 0,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _api = ApiService();
  late Future<HomeData> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.fetchHome();
  }

  @override
  void didUpdateWidget(HomeScreen old) {
    super.didUpdateWidget(old);
    if (old.refreshToken != widget.refreshToken) {
      setState(() => _future = _api.fetchHome());
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameBackground(
      child: SafeArea(
        child: FutureBuilder<HomeData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Erreur : ${snapshot.error}',
                      textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
                ),
              );
            }
            return _buildContent(snapshot.data!);
          },
        ),
      ),
    );
  }

  Widget _buildContent(HomeData data) {
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => _future = _api.fetchHome());
        await _future;
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(
            children: [
              Expanded(child: Text('Accueil', style: gameHeading(size: 32))),
              _StreakBadge(streak: data.streak),
            ],
          ),
          const SizedBox(height: 14),
          LevelCard(progress: data.progress),
          const SizedBox(height: 14),
          _QuestCard(quest: data.quest, onGoCapture: widget.onGoCapture),
          const SizedBox(height: 14),
          _LastCaptureCard(
            last: data.lastCapture,
            total: data.totalCaptured,
            onGoCapture: widget.onGoCapture,
            onGoBestiary: widget.onGoBestiary,
          ),
          const SizedBox(height: 14),
          _FriendsCard(friends: data.friendActivity),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    fadeScaleRoute(HistoryScreen(onGoCapture: widget.onGoCapture)),
                  ),
                  icon: const Icon(Icons.history_rounded, color: kAccent),
                  label: Text('Historique', style: gameHeading(size: 15, color: kAccent)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: kAccent.withValues(alpha: 0.6)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, fadeScaleRoute(const AchievementsScreen())),
                  icon: const Icon(Icons.emoji_events_rounded, color: kGold),
                  label: Text('Succès', style: gameHeading(size: 15, color: kGold)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: kGold.withValues(alpha: 0.6)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ],
          ),
        ].animate(interval: 60.ms).fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kSurfaceBorder),
      ),
      child: child,
    );
  }
}

/// Flamme + nombre de jours consécutifs. Grisée si on n'a pas encore capturé aujourd'hui.
class _StreakBadge extends StatelessWidget {
  final Streak streak;
  const _StreakBadge({required this.streak});

  @override
  Widget build(BuildContext context) {
    final alive = streak.current > 0;
    final color = !alive
        ? Colors.white38
        : streak.capturedToday
            ? const Color(0xFFFF8A3D)
            : const Color(0xFFFFB27A);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_fire_department_rounded, color: color, size: 20),
          const SizedBox(width: 4),
          Text('${streak.current}', style: gameHeading(size: 17, color: color)),
        ],
      ),
    );
  }
}

class _QuestCard extends StatelessWidget {
  final DailyQuest quest;
  final VoidCallback onGoCapture;
  const _QuestCard({required this.quest, required this.onGoCapture});

  @override
  Widget build(BuildContext context) {
    final color = quest.done ? kGold : kAccent;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(quest.done ? Icons.check_circle_rounded : Icons.flag_rounded, color: color, size: 18),
              const SizedBox(width: 6),
              Text('Quête du jour', style: gameHeading(size: 14, color: Colors.white70)),
            ],
          ),
          const SizedBox(height: 8),
          Text(quest.label, style: gameHeading(size: 18, color: quest.done ? kGold : Colors.white)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: quest.target == 0 ? 0 : quest.progress / quest.target,
                    minHeight: 9,
                    backgroundColor: Colors.white10,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('${quest.progress} / ${quest.target}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
          if (!quest.done) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onGoCapture,
                icon: const Icon(Icons.camera_alt_rounded, size: 16),
                label: const Text('Prendre une photo'),
              ),
            ),
          ] else
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Quête accomplie, reviens demain !', style: TextStyle(color: Colors.white54, fontSize: 12)),
            ),
        ],
      ),
    );
  }
}

class _LastCaptureCard extends StatelessWidget {
  final LastCapture? last;
  final int total;
  final VoidCallback onGoCapture;
  final VoidCallback onGoBestiary;

  const _LastCaptureCard({
    required this.last,
    required this.total,
    required this.onGoCapture,
    required this.onGoBestiary,
  });

  @override
  Widget build(BuildContext context) {
    final l = last;

    if (l == null) {
      return _Card(
        child: Column(
          children: [
            Text('Ton bestiaire est vide', style: gameHeading(size: 17)),
            const SizedBox(height: 6),
            const Text('Prends en photo ton premier animal pour le découvrir.',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onGoCapture,
              icon: const Icon(Icons.camera_alt_rounded),
              label: const Text('Prendre ma première photo'),
            ),
          ],
        ),
      );
    }

    final color = categoryColor(l.category);
    return GestureDetector(
      onTap: onGoBestiary,
      child: _Card(
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
                color: color.withValues(alpha: 0.15),
              ),
              child: ClipOval(
                child: l.photoUrl != null
                    ? Image.network(l.photoUrl!, fit: BoxFit.cover)
                    : Icon(categoryIcon(l.category), color: color),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dernière capture', style: gameHeading(size: 12, color: Colors.white54)),
                  Text(l.name, style: gameHeading(size: 18), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('$total animaux au total',
                      style: const TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white38, size: 16),
          ],
        ),
      ),
    );
  }
}

class _FriendsCard extends StatelessWidget {
  final List<FriendActivity> friends;
  const _FriendsCard({required this.friends});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Chez tes amis', style: gameHeading(size: 14, color: Colors.white70)),
          const SizedBox(height: 8),
          if (friends.isEmpty)
            const Text('Ajoute des amis depuis l\'onglet Amis avec leur code ami.',
                style: TextStyle(color: Colors.white38, fontSize: 13))
          else
            for (final f in friends)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: Colors.grey.shade800,
                      backgroundImage: f.avatarUrl != null ? NetworkImage(f.avatarUrl!) : null,
                      child: f.avatarUrl == null ? const Icon(Icons.person, size: 16, color: Colors.white38) : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: f.username, style: const TextStyle(fontWeight: FontWeight.bold)),
                            TextSpan(text: ' a trouvé : ${f.animalName}'),
                          ],
                        ),
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
