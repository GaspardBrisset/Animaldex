import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/medal.dart';

const Map<String, Color> _tierColors = {
  'bronze': Color(0xFFCD7F32),
  'silver': Color(0xFFC0C0C0),
  'gold': Color(0xFFFFD700),
  'platinum': Color(0xFFB9F2FF),
};

const Map<String, String> _tierLabels = {
  'bronze': 'Bronze',
  'silver': 'Argent',
  'gold': 'Or',
  'platinum': 'Platine',
};

class MedalBadge extends StatelessWidget {
  final Medal medal;

  const MedalBadge({super.key, required this.medal});

  @override
  Widget build(BuildContext context) {
    final hasTier = medal.tier != null;
    final color = hasTier ? _tierColors[medal.tier]! : Colors.white24;

    return Container(
      width: 100,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: hasTier ? color : Colors.white12, width: hasTier ? 2 : 1),
      ),
      child: Column(
        children: [
          Icon(
            Icons.military_tech,
            color: color,
            size: 32,
          ),
          const SizedBox(height: 6),
          Text(
            medal.country,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
          ),
          Text(
            hasTier ? _tierLabels[medal.tier]! : 'Aucune',
            style: TextStyle(color: hasTier ? color : Colors.white38, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            '${medal.capturedCount}/${medal.totalSpecies} (${medal.percentage.toStringAsFixed(0)}%)',
            style: const TextStyle(color: Colors.white38, fontSize: 10),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
