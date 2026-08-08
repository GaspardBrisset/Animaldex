import 'package:flutter/material.dart';
import '../models/animal.dart';
import '../models/stats.dart';
import '../services/api_service.dart';
import '../utils/page_transitions.dart';
import '../widgets/animal_card.dart';
import 'animal_detail_screen.dart';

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

class CollectionScreen extends StatefulWidget {
  final List<Animal> animals;
  final String countryCode;
  final ValueChanged<String> onCountryChanged;

  const CollectionScreen({
    super.key,
    required this.animals,
    required this.countryCode,
    required this.onCountryChanged,
  });

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  final ApiService _apiService = ApiService();
  String? _selectedCategory; // null = toutes les catégories
  List<Country> _countries = [];

  @override
  void initState() {
    super.initState();
    _loadCountries();
  }

  Future<void> _loadCountries() async {
    try {
      final countries = await _apiService.fetchCountries();
      if (mounted) setState(() => _countries = countries);
    } catch (_) {
      // silencieux : le sélecteur reste juste indisponible si ça échoue
    }
  }

  List<Animal> get _filteredAnimals {
    if (_selectedCategory == null) return widget.animals;
    return widget.animals.where((a) => a.category == _selectedCategory).toList();
  }

  /// Les catégories réellement présentes dans le pays sélectionné, dans un ordre stable.
  List<String> get _availableCategories {
    final present = widget.animals.map((a) => a.category).toSet();
    return _categoryLabels.keys.where(present.contains).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('Bestiaire'),
        backgroundColor: const Color(0xFF1E1E1E),
        actions: [
          if (_countries.isNotEmpty)
            PopupMenuButton<String>(
              icon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.countryCode, style: const TextStyle(color: Colors.white)),
                  const Icon(Icons.arrow_drop_down, color: Colors.white),
                ],
              ),
              color: const Color(0xFF1E1E1E),
              onSelected: widget.onCountryChanged,
              itemBuilder: (context) => _countries
                  .map((c) => PopupMenuItem(
                        value: c.code,
                        child: Text(c.name, style: const TextStyle(color: Colors.white)),
                      ))
                  .toList(),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          if (_availableCategories.isNotEmpty) _buildCategoryChips(),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, 0.02), end: Offset.zero)
                      .animate(animation),
                  child: child,
                ),
              ),
              child: _filteredAnimals.isEmpty
                  ? const Center(
                      key: ValueKey('empty'),
                      child: Text(
                        'Aucun animal dans cette catégorie.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    )
                  : GridView.builder(
                      key: ValueKey('${widget.countryCode}-${_selectedCategory ?? 'all'}'),
                      padding: const EdgeInsets.all(12),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.85,
                      ),
                      itemCount: _filteredAnimals.length,
                      itemBuilder: (context, index) {
                        final animal = _filteredAnimals[index];
                        return AnimalCard(
                          animal: animal,
                          onTap: () {
                            Navigator.push(context, fadeScaleRoute(AnimalDetailScreen(animal: animal)));
                          },
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          _CategoryChip(
            label: 'Tous',
            selected: _selectedCategory == null,
            onTap: () => setState(() => _selectedCategory = null),
          ),
          for (final category in _availableCategories)
            _CategoryChip(
              label: _categoryLabels[category] ?? category,
              selected: _selectedCategory == category,
              onTap: () => setState(() => _selectedCategory = category),
            ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        backgroundColor: const Color(0xFF1E1E1E),
        selectedColor: Colors.green,
        labelStyle: TextStyle(color: selected ? Colors.white : Colors.white70),
      ),
    );
  }
}
