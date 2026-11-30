import 'package:flutter/material.dart';
import '../models/stats.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/country_names.dart';
import '../utils/page_transitions.dart';
import '../widgets/level_card.dart';
import 'friend_medals_screen.dart';

const Map<String, String> _categoryLabels = {
  'mammal': 'Mammifères',
  'bird': 'Oiseaux',
  'reptile': 'Reptiles',
  'amphibian': 'Amphibiens',
  'fish': 'Poissons',
  'insect': 'Insectes',
  'arachnid': 'Arachnides',
  'mollusk': 'Mollusques',
};

/// Profil d'un ami : ses statistiques comparées aux tiennes + accès à ses médailles.
class FriendStatsScreen extends StatefulWidget {
  final int friendId;
  final String friendUsername;

  const FriendStatsScreen({super.key, required this.friendId, required this.friendUsername});

  @override
  State<FriendStatsScreen> createState() => _FriendStatsScreenState();
}

class _FriendStatsScreenState extends State<FriendStatsScreen> {
  final ApiService _apiService = ApiService();
  late Future<FriendComparison> _future;

  @override
  void initState() {
    super.initState();
    _future = _apiService.fetchFriendComparison(widget.friendId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GameBackground(
        child: SafeArea(
          child: FutureBuilder<FriendComparison>(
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
              return _buildContent(snapshot.data!);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent(FriendComparison data) {
    final me = data.me;
    final friend = data.friend;
    final categories = <String>{...me.byCategory.keys, ...friend.byCategory.keys}
        .where(_categoryLabels.containsKey)
        .toList()
      ..sort((a, b) => (friend.byCategory[b] ?? 0).compareTo(friend.byCategory[a] ?? 0));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            ),
            Expanded(child: Text(data.friendUsername, style: gameHeading(size: 26))),
            TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                fadeScaleRoute(
                  FriendMedalsScreen(friendId: widget.friendId, friendUsername: data.friendUsername),
                ),
              ),
              icon: const Icon(Icons.workspace_premium_rounded, color: kGold, size: 18),
              label: Text('Médailles', style: gameHeading(size: 14, color: kGold)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LevelCard(progress: friend.progress),
        const SizedBox(height: 12),
        _Legend(friendName: data.friendUsername),
        const SizedBox(height: 12),
        _Section(
          title: 'Espèces découvertes',
          child: _VsRow(
            label: 'Total',
            icon: Icons.pets,
            color: kAccent,
            mine: me.totalCaptured,
            theirs: friend.totalCaptured,
          ),
        ),
        _Section(
          title: 'Par catégorie',
          child: Column(
            children: [
              for (final c in categories)
                _VsRow(
                  label: _categoryLabels[c]!,
                  icon: categoryIcon(c),
                  color: categoryColor(c),
                  mine: me.byCategory[c] ?? 0,
                  theirs: friend.byCategory[c] ?? 0,
                ),
              if (categories.isEmpty) const _Empty(),
            ],
          ),
        ),
        _Section(
          title: 'Raretés',
          child: Column(
            children: [
              for (final key in const ['legendary', 'rare', 'uncommon', 'common'])
                _VsRow(
                  label: rarityOf(key).label,
                  icon: Icons.diamond_rounded,
                  color: rarityOf(key).color,
                  mine: me.byRarity[key] ?? 0,
                  theirs: friend.byRarity[key] ?? 0,
                ),
            ],
          ),
        ),
        _Section(
          title: 'Pays de ${data.friendUsername}',
          child: Column(
            children: [
              for (final p in friend.byCountry.take(6)) _CountryRow(progress: p),
              if (friend.byCountry.isEmpty) const _Empty(),
            ],
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final String friendName;
  const _Legend({required this.friendName});

  @override
  Widget build(BuildContext context) {
    Widget dot(Color c, String t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(t, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [dot(kAccent, 'Toi'), const SizedBox(width: 20), dot(kAccentAlt, friendName)],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kSurfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: gameHeading(size: 15, color: Colors.white70)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// Ligne de comparaison : deux barres (toi en turquoise, l'ami en bleu) sur la même échelle.
class _VsRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final int mine;
  final int theirs;

  const _VsRow({
    required this.label,
    required this.icon,
    required this.color,
    required this.mine,
    required this.theirs,
  });

  @override
  Widget build(BuildContext context) {
    final max = (mine > theirs ? mine : theirs).clamp(1, 1 << 30);

    Widget bar(int value, Color c) => Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: value / max,
                  minHeight: 7,
                  backgroundColor: Colors.white10,
                  valueColor: AlwaysStoppedAnimation(c),
                ),
              ),
            ),
            SizedBox(
              width: 34,
              child: Text('$value',
                  textAlign: TextAlign.right, style: const TextStyle(color: Colors.white, fontSize: 12)),
            ),
          ],
        );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 4),
          bar(mine, kAccent),
          const SizedBox(height: 3),
          bar(theirs, kAccentAlt),
        ],
      ),
    );
  }
}

class _CountryRow extends StatelessWidget {
  final CountryProgress progress;
  const _CountryRow({required this.progress});

  @override
  Widget build(BuildContext context) {
    final percent = (progress.ratio * 100).round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(countryName(progress.country),
                    style: const TextStyle(color: Colors.white, fontSize: 13)),
              ),
              Text('${progress.captured} / ${progress.total} · $percent %',
                  style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress.ratio,
              minHeight: 7,
              backgroundColor: Colors.white10,
              valueColor: const AlwaysStoppedAnimation(kAccentAlt),
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) =>
      const Text('Rien pour l\'instant.', style: TextStyle(color: Colors.white38, fontSize: 13));
}
