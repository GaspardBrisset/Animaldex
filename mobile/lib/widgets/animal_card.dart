import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/animal.dart';
import '../theme/app_theme.dart';
import '../utils/category_silhouettes.dart';

// Palette "case de boîte Pokémon Home" : lilas clair, bandeau supérieur numéroté.
const Color _kCardBody = Color(0xFFF3E1F3);
const Color _kLockedHeader = Color(0xFFBBA5DE);
const Color _kLockedDot = Color(0xFF9D89C7);
const Color _kLockedSilhouette = Color(0xFFB7A2D6);
const Color _kInk = Color(0xFF4B3A78);

/// Carte d'un animal façon Pokémon Home :
/// - non découvert = case lilas pâle, silhouette de la catégorie dans un cercle, "???"
/// - capturé = bandeau à la couleur de la catégorie, photo ronde, nom lisible.
class AnimalCard extends StatelessWidget {
  final Animal animal;
  final VoidCallback onTap;
  final int index;

  const AnimalCard({
    super.key,
    required this.animal,
    required this.onTap,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    final color = categoryColor(animal.category);
    final captured = animal.captured;
    final rarity = rarityOf(animal.rarity);
    final legendary = animal.rarity == 'legendary';
    // Les couleurs de rareté sont pensées pour fond sombre : on les fonce sur fond clair.
    final rarityInk = HSLColor.fromColor(rarity.color).withLightness(0.42).toColor();

    final card = GestureDetector(
      onTap: onTap,
      child: Hero(
        tag: 'animal-${animal.id}',
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              if (captured && legendary)
                BoxShadow(color: kGold.withValues(alpha: 0.75), blurRadius: 18, spreadRadius: 1),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: ColoredBox(
              color: _kCardBody,
              child: Column(
                children: [
                  _Header(index: index, captured: captured, color: color, sparkle: captured && legendary),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Center(child: _buildCircle(color)),
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(7, 4, 7, 5),
                    color: Colors.white.withValues(alpha: 0.55),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                captured ? animal.name : '???',
                                style: gameHeading(
                                  size: 12,
                                  color: captured ? _kInk : _kLockedSilhouette,
                                ).copyWith(height: 1.1),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                animal.habitat,
                                style: TextStyle(
                                  color: _kInk.withValues(alpha: 0.55),
                                  fontSize: 9,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        // La rareté reste visible même si l'animal n'est pas découvert.
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < rarity.stars; i++)
                              Icon(Icons.diamond_rounded, size: 8, color: rarityInk),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final animated = card.animate().fadeIn(duration: 300.ms).scale(begin: const Offset(0.9, 0.9));

    if (captured && legendary) {
      // Légendaire : reflet doré qui balaie la carte en boucle, comme une carte holographique.
      return animated
          .animate(onPlay: (c) => c.repeat())
          .shimmer(duration: 2400.ms, color: const Color(0xCCFFE08A), angle: 0.6);
    }

    return captured
        ? animated.shimmer(delay: 300.ms, duration: 1200.ms, color: Colors.white38)
        : animated;
  }

  /// Médaillon rond : photo de l'animal si capturé, silhouette de sa catégorie sinon.
  Widget _buildCircle(Color color) {
    final url = animal.photoUrl;

    return AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: animal.captured ? 0.8 : 0.35),
          border: animal.captured ? Border.all(color: color, width: 2) : null,
        ),
        child: ClipOval(
          child: animal.captured && url != null
              ? Image.network(url, fit: BoxFit.cover, width: double.infinity, height: double.infinity)
              : Padding(
                  padding: const EdgeInsets.all(12),
                  child: SvgPicture.asset(
                    silhouetteForCategory(animal.category),
                    colorFilter: ColorFilter.mode(
                      animal.captured ? color.withValues(alpha: 0.7) : _kLockedSilhouette,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Bandeau supérieur "● N° 001".
class _Header extends StatelessWidget {
  final int index;
  final bool captured;
  final Color color;
  final bool sparkle;
  const _Header({required this.index, required this.captured, required this.color, this.sparkle = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      color: captured ? color : _kLockedHeader,
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: captured ? kGold : _kLockedDot,
            ),
            child: captured
                ? const Icon(Icons.check_rounded, size: 9, color: Colors.black87)
                : null,
          ),
          const SizedBox(width: 5),
          Text(
            'N° ${(index + 1).toString().padLeft(3, '0')}',
            style: gameHeading(size: 12, color: Colors.white),
          ),
          if (sparkle) ...[
            const Spacer(),
            const Icon(Icons.auto_awesome, size: 13, color: kGold)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .fade(begin: 0.3, end: 1, duration: 900.ms)
                .scale(begin: const Offset(0.7, 0.7), end: const Offset(1.15, 1.15), duration: 900.ms),
          ],
        ],
      ),
    );
  }
}
