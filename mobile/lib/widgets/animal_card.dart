import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/animal.dart';

// Matrice de désaturation complète (niveaux de gris)
const List<double> _grayscaleMatrix = [
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0, 0, 0, 1, 0,
];

class AnimalCard extends StatelessWidget {
  final Animal animal;
  final VoidCallback onTap;

  const AnimalCard({super.key, required this.animal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final card = GestureDetector(
      onTap: onTap,
      child: Hero(
        tag: 'animal-${animal.id}',
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: const Color(0xFF1E1E1E),
            border: Border.all(
              color: animal.captured ? Colors.green.shade400 : Colors.white12,
              width: animal.captured ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Expanded(
                child: animal.photoUrl != null
                    ? (animal.captured
                        ? Image.network(animal.photoUrl!, fit: BoxFit.cover, width: double.infinity)
                        : ColorFiltered(
                            colorFilter: const ColorFilter.matrix(_grayscaleMatrix),
                            child: Opacity(
                              opacity: 0.5,
                              child: Image.network(
                                animal.photoUrl!,
                                fit: BoxFit.cover,
                                width: double.infinity,
                              ),
                            ),
                          ))
                    : Container(color: Colors.grey.shade800),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      animal.captured ? animal.name : '???',
                      style: TextStyle(
                        color: animal.captured ? Colors.white : Colors.white38,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${animal.category} · ${animal.habitat}',
                      style: const TextStyle(color: Colors.white38, fontSize: 9),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final animated = card.animate().fadeIn(duration: 300.ms).scale(begin: const Offset(0.9, 0.9));

    return animal.captured
        ? animated.shimmer(delay: 200.ms, duration: 1000.ms, color: Colors.white38)
        : animated;
  }
}
