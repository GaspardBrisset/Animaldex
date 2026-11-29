import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/animal.dart';
import '../utils/page_transitions.dart';
import 'animal_detail_screen.dart';

/// Écran de transition entre la confirmation d'une capture et sa fiche
/// détaillée : effet de brillance + étincelles, comme une "révélation".
class CaptureRevealScreen extends StatefulWidget {
  final Uint8List photo;
  final Animal animal;

  const CaptureRevealScreen({super.key, required this.photo, required this.animal});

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
    Future.delayed(const Duration(milliseconds: 2600), () {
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
                colors: [Colors.green.withOpacity(0.45), Colors.transparent],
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
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 22)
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
              const Text(
                'Ajouté au bestiaire !',
                style: TextStyle(color: Colors.greenAccent, fontSize: 14),
              ).animate(delay: 1100.ms).fadeIn(duration: 400.ms),
            ],
          ),
        ],
      ),
    );
  }
}
