import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/animal.dart';
import '../theme/app_theme.dart';
import '../utils/category_silhouettes.dart';

/// Carte d'un animal façon "case de boîte" Pokémon Home :
/// capturé = cadre lumineux à la couleur de sa catégorie,
/// non découvert = photo très floutée + cadenas.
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

    final card = GestureDetector(
      onTap: onTap,
      child: Hero(
        tag: 'animal-${animal.id}',
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: captured
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [color, color.withValues(alpha: 0.35)],
                  )
                : null,
            color: captured ? null : kSurfaceBorder,
            boxShadow: [
              if (captured)
                BoxShadow(
                  color: color.withValues(alpha: 0.45),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: EdgeInsets.all(captured ? 2.5 : 1),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(captured ? 17.5 : 19),
            child: ColoredBox(
              color: kSurface,
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _buildPicture(color),
                        Positioned(
                          top: 6,
                          left: 6,
                          child: _NumberBadge(index: index, color: color),
                        ),
                        if (!captured)
                          const Center(
                            child: Icon(Icons.lock_rounded, color: Colors.white54, size: 26),
                          ),
                        if (captured)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: kGold,
                              ),
                              child: const Icon(Icons.check_rounded, size: 11, color: Colors.black87),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.28),
                      border: Border(top: BorderSide(color: color.withValues(alpha: captured ? 0.6 : 0.2))),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          captured ? animal.name : '???',
                          style: gameHeading(
                            size: 13,
                            color: captured ? Colors.white : Colors.white38,
                          ).copyWith(height: 1.1),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(categoryIcon(animal.category), size: 10, color: color),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                animal.habitat,
                                style: const TextStyle(color: Colors.white38, fontSize: 9),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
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

    return captured
        ? animated.shimmer(delay: 300.ms, duration: 1200.ms, color: Colors.white24)
        : animated;
  }

  Widget _buildPicture(Color color) {
    final url = animal.photoUrl;

    if (url == null) {
      return ColoredBox(
        color: color.withValues(alpha: 0.12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SvgPicture.asset(
            silhouetteForCategory(animal.category),
            colorFilter: ColorFilter.mode(color.withValues(alpha: 0.5), BlendMode.srcIn),
          ),
        ),
      );
    }

    if (animal.captured) {
      return Image.network(url, fit: BoxFit.cover, width: double.infinity);
    }

    // Non découvert : photo très floutée, teintée à la couleur de la catégorie.
    return ClipRect(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: ColorFiltered(
          colorFilter: ColorFilter.mode(color.withValues(alpha: 0.35), BlendMode.modulate),
          child: Image.network(url, fit: BoxFit.cover, width: double.infinity),
        ),
      ),
    );
  }
}

class _NumberBadge extends StatelessWidget {
  final int index;
  final Color color;
  const _NumberBadge({required this.index, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Text(
        '#${(index + 1).toString().padLeft(3, '0')}',
        style: gameHeading(size: 10, color: Colors.white70),
      ),
    );
  }
}
