import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class HumanEasterEggScreen extends StatelessWidget {
  final Uint8List photo;
  final VoidCallback onClose;

  const HumanEasterEggScreen({super.key, required this.photo, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgBottom,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      1.2, 0, 0, 0, -20,
                      0, 1.0, 0, 0, -20,
                      0, 0, 0.9, 0, -10,
                      0, 0, 0, 1, 0,
                    ]),
                    child: Image.memory(photo, height: 280, width: double.infinity, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Homo sapiens',
                  style: TextStyle(color: Colors.redAccent, fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const Text(
                  '« Humain »',
                  style: TextStyle(color: Colors.white54, fontStyle: FontStyle.italic, fontSize: 16),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: kSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '⚠️ Créature la moins intéressante du monde.',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Présente absolument partout, du sommet des montagnes au fond '
                        'des centres commerciaux. Ne vole pas, ne nage pas particulièrement '
                        'bien, mais compense par une capacité impressionnante à construire '
                        'des parkings à la place des forêts.',
                        style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Régime alimentaire : tout, y compris des choses qui ne devraient '
                        'clairement pas être mangées à 3h du matin.',
                        style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Habitat : partout, malheureusement. Connu pour polluer son propre '
                        'écosystème puis s\'étonner que ça se passe mal.',
                        style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Statut de conservation : aucune inquiétude à avoir, il y en a bien trop.',
                        style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Cette fiche ne compte pas dans ta collection. Retourne dehors '
                  'chercher un vrai animal !',
                  style: TextStyle(color: Colors.white38, fontSize: 12, fontStyle: FontStyle.italic),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: onClose,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: kSurface,
                    border: Border.all(color: Colors.redAccent, width: 2),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 8),
                    ],
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 28),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
