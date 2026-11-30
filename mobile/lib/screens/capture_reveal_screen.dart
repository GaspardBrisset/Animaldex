import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/animal.dart';
import '../models/stats.dart';
import '../theme/app_theme.dart';
import '../utils/page_transitions.dart';
import 'animal_detail_screen.dart';

/// Écran de transition entre la confirmation d'une capture et sa fiche
/// détaillée : effet de brillance + étincelles, comme une "révélation".
class CaptureRevealScreen extends StatefulWidget {
  final Uint8List photo;
  final Animal animal;
  final CaptureReward? reward;

  const CaptureRevealScreen({super.key, required this.photo, required this.animal, this.reward});

  @override
  State<CaptureRevealScreen> createState() => _CaptureRevealScreenState();
}

class _CaptureRevealScreenState extends State<CaptureRevealScreen> {
  static const List<(Alignment, int)> _sparkles = [
    (Alignment(-0.9, -0.7), 300),
    (Alignment(0.9, -0.6), 500),
    (Alignment(-0.8, 0.6), 700),
    (Alignment(0.85, 0.7), 400),
    (Alignment(0.0, -0.95), 600),
    (Alignment(-0.3, 0.9), 800),
  ];

  @override
  void initState() {
    super.initState();
    // Plus long quand il y a un niveau ou un titre à lire.
    final extra = (widget.reward?.leveledUp ?? false) ? 1200 : 0;
    Future.delayed(Duration(milliseconds: 2900 + extra), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        fadeScaleRoute(
          AnimalDetailScreen(
            animal: widget.animal.copyWith(captured: true),
            localUserPhoto: widget.photo,
            onClose: () => Navigator.pop(context),
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final reward = widget.reward;
    final legendary = widget.animal.rarity == 'legendary';
    final haloColor = legendary ? kGold : Colors.green;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        alignment: Alignment.center,
        children: [
          // Halo lumineux qui pulse en fond
          Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [haloColor.withValues(alpha: legendary ? 0.6 : 0.45), Colors.transparent],
              ),
            ),
          )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scale(
                duration: 900.ms,
                begin: const Offset(0.8, 0.8),
                end: const Offset(1.25, 1.25),
              ),

          // Étincelles autour de la photo
          for (final sparkle in _sparkles)
            Align(
              alignment: sparkle.$1,
              child: Icon(Icons.auto_awesome, color: legendary ? kGold : Colors.white, size: legendary ? 28 : 22)
                  .animate(delay: sparkle.$2.ms)
                  .fadeIn(duration: 250.ms)
                  .scale(begin: const Offset(0.4, 0.4), end: const Offset(1.1, 1.1))
                  .then(delay: 400.ms)
                  .fadeOut(duration: 500.ms),
            ),

          // La photo elle-même : apparition + effet de brillance qui balaie
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  width: 220,
                  height: 220,
                  child: Image.memory(widget.photo, fit: BoxFit.cover),
                ),
              )
                  .animate()
                  .scale(
                    duration: 650.ms,
                    curve: Curves.elasticOut,
                    begin: const Offset(0.3, 0.3),
                    end: const Offset(1, 1),
                  )
                  .shimmer(delay: 500.ms, duration: 1100.ms, color: Colors.white70),
              const SizedBox(height: 24),
              Text(
                widget.animal.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ).animate(delay: 900.ms).fadeIn(duration: 400.ms).slideY(begin: 0.2, end: 0),
              const SizedBox(height: 6),
              Text(
                legendary ? 'Capture légendaire !' : 'Ajouté au bestiaire !',
                style: TextStyle(color: legendary ? kGold : Colors.greenAccent, fontSize: 14),
              ).animate(delay: 1100.ms).fadeIn(duration: 400.ms),
              if (reward != null && reward.xpGained > 0) ...[
                const SizedBox(height: 14),
                _XpPill(xp: reward.xpGained)
                    .animate(delay: 1400.ms)
                    .fadeIn(duration: 250.ms)
                    .scale(begin: const Offset(0.5, 0.5), curve: Curves.elasticOut, duration: 600.ms)
                    .slideY(begin: 0.6, end: 0, duration: 400.ms),
              ],
              if (reward != null && reward.leveledUp) ...[
                const SizedBox(height: 14),
                _LevelUpBanner(level: reward.level, newTitle: reward.newTitle)
                    .animate(delay: 2200.ms)
                    .fadeIn(duration: 300.ms)
                    .scale(begin: const Offset(0.6, 0.6), curve: Curves.elasticOut, duration: 700.ms)
                    .shimmer(delay: 2900.ms, duration: 900.ms, color: Colors.white70),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Pastille "+60 XP".
class _XpPill extends StatelessWidget {
  final int xp;
  const _XpPill({required this.xp});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: kAccent.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kAccent),
      ),
      child: Text('+$xp XP', style: gameHeading(size: 20, color: kAccent)),
    );
  }
}

/// Bandeau "Niveau supérieur !" (avec le nouveau titre si on en débloque un).
class _LevelUpBanner extends StatelessWidget {
  final int level;
  final String? newTitle;
  const _LevelUpBanner({required this.level, this.newTitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      decoration: BoxDecoration(
        color: kGold.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kGold, width: 2),
        boxShadow: [BoxShadow(color: kGold.withValues(alpha: 0.45), blurRadius: 18)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Niveau supérieur !', style: gameHeading(size: 18, color: kGold)),
          Text('Niveau $level', style: gameHeading(size: 14, color: Colors.white)),
          if (newTitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('Nouveau titre : $newTitle',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ),
        ],
      ),
    );
  }
}
