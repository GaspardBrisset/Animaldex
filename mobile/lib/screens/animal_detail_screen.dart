import 'dart:typed_data';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../models/animal.dart';
import '../theme/app_theme.dart';
import '../utils/country_names.dart';
import '../widgets/authenticated_network_image.dart';

const List<double> _grayscaleMatrix = [
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0.2126, 0.7152, 0.0722, 0, 0,
  0, 0, 0, 1, 0,
];

class AnimalDetailScreen extends StatefulWidget {
  final Animal animal;
  /// Photo tout juste prise par l'utilisateur (flux caméra), pas encore hébergée.
  final Uint8List? localUserPhoto;
  /// Si fourni, affiche un bouton central de fermeture au lieu du comportement par défaut.
  final VoidCallback? onClose;

  const AnimalDetailScreen({
    super.key,
    required this.animal,
    this.localUserPhoto,
    this.onClose,
  });

  @override
  State<AnimalDetailScreen> createState() => _AnimalDetailScreenState();
}

class _AnimalDetailScreenState extends State<AnimalDetailScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  Widget build(BuildContext context) {
    final animal = widget.animal;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 320,
                backgroundColor: const Color(0xFF1E1E1E),
                automaticallyImplyLeading: widget.onClose == null,
                flexibleSpace: FlexibleSpaceBar(
                  background: Hero(
                    tag: 'animal-${animal.id}',
                    child: animal.captured
                        ? _CapturedPhotoCarousel(
                            animal: animal,
                            localUserPhoto: widget.localUserPhoto,
                            pageController: _pageController,
                            onPageChanged: (i) => setState(() => _currentPage = i),
                          )
                        : _LockedPhoto(animal: animal),
                  ),
                ),
              ),
              if (animal.captured)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(2, (i) {
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _currentPage == i ? Colors.green : Colors.white24,
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 20, 20, widget.onClose != null ? 100 : 20),
                  child: animal.captured
                      ? _UnlockedInfo(animal: animal)
                      : _LockedInfo(animal: animal),
                ),
              ),
            ],
          ),
          if (widget.onClose != null)
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: widget.onClose,
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF1E1E1E),
                      border: Border.all(color: Colors.green, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.4),
                          blurRadius: 8,
                        ),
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

/// Photo grisée + cadenas pour un animal non capturé
class _LockedPhoto extends StatelessWidget {
  final Animal animal;
  const _LockedPhoto({required this.animal});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        animal.photoUrl != null
            ? ClipRect(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.matrix(_grayscaleMatrix),
                    child: Opacity(
                      opacity: 0.5,
                      child: Image.network(animal.photoUrl!, fit: BoxFit.cover),
                    ),
                  ),
                ),
              )
            : Container(color: Colors.grey.shade900),
        const Center(
          child: Icon(Icons.lock, color: Colors.white38, size: 48),
        ),
      ],
    );
  }
}

/// Infos limitées pour un animal non découvert : catégorie + habitat uniquement
class _LockedInfo extends StatelessWidget {
  final Animal animal;
  const _LockedInfo({required this.animal});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Non découvert',
          style: TextStyle(color: Colors.white38, fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _RarityChip(rarity: animal.rarity),
        const SizedBox(height: 12),
        _InfoRow(label: 'Catégorie', value: animal.category, dimmed: true),
        _InfoRow(label: 'Lieu de vie', value: animal.habitat, dimmed: true),
        const SizedBox(height: 20),
        const Text(
          'Prends une photo de cet animal pour débloquer sa fiche complète.',
          style: TextStyle(color: Colors.white54, fontSize: 14),
        ),
      ],
    );
  }
}

/// Carrousel swipable : photo perso (page 0) <-> photo officielle (page 1)
class _CapturedPhotoCarousel extends StatelessWidget {
  final Animal animal;
  final Uint8List? localUserPhoto;
  final PageController pageController;
  final ValueChanged<int> onPageChanged;

  const _CapturedPhotoCarousel({
    required this.animal,
    required this.pageController,
    required this.onPageChanged,
    this.localUserPhoto,
  });

  @override
  Widget build(BuildContext context) {
    return PageView(
      controller: pageController,
      onPageChanged: onPageChanged,
      children: [
        // Page 0 : la photo prise par l'utilisateur (locale si dispo, sinon hébergée)
        if (localUserPhoto != null)
          Image.memory(localUserPhoto!, fit: BoxFit.cover)
        else if (animal.userPhotoUrl != null)
          AuthenticatedNetworkImage(url: animal.userPhotoUrl!)
        else
          Container(
            color: Colors.grey.shade900,
            child: const Center(
              child: Text('Photo perso non disponible', style: TextStyle(color: Colors.white54)),
            ),
          ),
        // Page 1 : la belle photo officielle (API)
        animal.photoUrl != null
            ? Image.network(animal.photoUrl!, fit: BoxFit.cover)
            : Container(color: Colors.grey.shade900),
      ],
    );
  }
}

/// Infos complètes pour un animal capturé (identiques quelle que soit la photo affichée)
class _UnlockedInfo extends StatelessWidget {
  final Animal animal;

  const _UnlockedInfo({required this.animal});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          animal.name,
          style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          animal.scientificName,
          style: const TextStyle(color: Colors.white54, fontStyle: FontStyle.italic, fontSize: 16),
        ),
        const SizedBox(height: 10),
        _RarityChip(rarity: animal.rarity),
        const SizedBox(height: 12),
        _InfoRow(label: 'Catégorie', value: animal.category),
        _InfoRow(label: 'Lieu de vie', value: animal.habitat),
        _InfoRow(
          label: 'Pays',
          value: animal.countries.isEmpty
              ? 'Hors catalogue'
              : animal.countries.map(countryName).join(', '),
        ),
        _InfoRow(label: 'Observations', value: '${animal.observationsCount}'),
        if (animal.description != null) ...[
          const SizedBox(height: 16),
          Text(
            animal.description!,
            style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
          ),
        ],
        const SizedBox(height: 12),
        const Text(
          '← Glisse la photo pour comparer ta capture et la photo officielle',
          style: TextStyle(color: Colors.white38, fontSize: 12, fontStyle: FontStyle.italic),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool dimmed;

  const _InfoRow({required this.label, required this.value, this.dimmed = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: Colors.white54)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: dimmed ? Colors.white38 : Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pastille de rareté (Commun → Légendaire).
class _RarityChip extends StatelessWidget {
  final String rarity;
  const _RarityChip({required this.rarity});

  @override
  Widget build(BuildContext context) {
    final r = rarityOf(rarity);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: r.color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: r.color),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < r.stars; i++) Icon(Icons.diamond_rounded, size: 12, color: r.color),
            const SizedBox(width: 6),
            Text(r.label, style: gameHeading(size: 13, color: r.color)),
          ],
        ),
      ),
    );
  }
}
