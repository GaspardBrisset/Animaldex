import 'package:flutter/material.dart';
import '../models/stats.dart';
import '../theme/app_theme.dart';

/// Carte niveau : badge de niveau, titre, barre d'XP vers le niveau suivant.
class LevelCard extends StatelessWidget {
  final PlayerProgress progress;
  final String? name;

  const LevelCard({super.key, required this.progress, this.name});

  @override
  Widget build(BuildContext context) {
    final p = progress;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kGold.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kGold,
              boxShadow: [BoxShadow(color: kGold.withValues(alpha: 0.4), blurRadius: 12)],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('NIV', style: gameHeading(size: 9, color: Colors.black54).copyWith(height: 1)),
                Text('${p.level}', style: gameHeading(size: 22, color: Colors.black87).copyWith(height: 1)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.title, style: gameHeading(size: 17, color: kGold)),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: p.ratio,
                    minHeight: 9,
                    backgroundColor: Colors.white10,
                    valueColor: const AlwaysStoppedAnimation(kAccent),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${p.xpIntoLevel} / ${p.xpForNextLevel} XP'
                  '${p.nextTitle != null ? ' · prochain titre : ${p.nextTitle} (niv. ${p.nextTitleLevel})' : ''}',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
