import 'package:flutter/material.dart';
import '../models/animal.dart';
import '../services/api_service.dart';
import '../widgets/animated_bottom_nav.dart';
import 'collection_screen.dart';
import 'camera_screen.dart';
import 'profile_screen.dart';

/// Écran racine avec la navigation en bas.
/// Onglet par défaut : le bestiaire (liste).
/// Gère le pays actuellement sélectionné et partage la liste d'animaux
/// correspondante entre les onglets Bestiaire et Capturer.
class RootScreen extends StatefulWidget {
  final String countryCode;

  const RootScreen({super.key, required this.countryCode});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int _selectedIndex = 0; // 0 = bestiaire par défaut
  final ApiService _apiService = ApiService();

  late String _countryCode;
  late Future<List<Animal>> _animalsFuture;

  @override
  void initState() {
    super.initState();
    _countryCode = widget.countryCode;
    _animalsFuture = _apiService.fetchAnimals(_countryCode);
  }

  void _changeCountry(String newCountryCode) {
    setState(() {
      _countryCode = newCountryCode;
      _animalsFuture = _apiService.fetchAnimals(_countryCode);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<Animal>>(
        future: _animalsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Erreur : ${snapshot.error}',
                style: const TextStyle(color: Colors.redAccent),
              ),
            );
          }

          final animals = snapshot.data ?? [];

          return IndexedStack(
            index: _selectedIndex,
            children: [
              CollectionScreen(
                animals: animals,
                countryCode: _countryCode,
                onCountryChanged: _changeCountry,
              ),
              CameraScreen(animals: animals, countryCode: _countryCode),
              const ProfileScreen(),
            ],
          );
        },
      ),
      bottomNavigationBar: AnimatedBottomNav(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          NavItem(icon: Icons.grid_view, label: 'Bestiaire'),
          NavItem(icon: Icons.camera_alt, label: 'Capturer'),
          NavItem(icon: Icons.person, label: 'Profil'),
        ],
      ),
    );
  }
}
