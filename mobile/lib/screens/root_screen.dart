import 'package:flutter/material.dart';
import '../widgets/animated_bottom_nav.dart';
import 'collection_screen.dart';
import 'camera_screen.dart';
import 'profile_screen.dart';

/// Écran racine avec la navigation en bas.
/// Onglet par défaut : le bestiaire (liste).
/// Gère le pays actuellement sélectionné, partagé entre les onglets Bestiaire et Capturer.
class RootScreen extends StatefulWidget {
  final String countryCode;

  const RootScreen({super.key, required this.countryCode});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int _selectedIndex = 0; // 0 = bestiaire par défaut

  late String _countryCode;

  /// Incrémenté à chaque retour sur le Bestiaire pour qu'il se recharge
  /// (une capture a pu être faite entre-temps).
  int _bestiaryRefresh = 0;

  @override
  void initState() {
    super.initState();
    _countryCode = widget.countryCode;
  }

  void _changeCountry(String newCountryCode) {
    setState(() => _countryCode = newCountryCode);
  }

  void _selectTab(int index) {
    setState(() {
      if (index == 0 && _selectedIndex != 0) _bestiaryRefresh++;
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          CollectionScreen(
            countryCode: _countryCode,
            onCountryChanged: _changeCountry,
            refreshToken: _bestiaryRefresh,
          ),
          CameraScreen(countryCode: _countryCode),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: AnimatedBottomNav(
        currentIndex: _selectedIndex,
        onTap: _selectTab,
        items: const [
          NavItem(icon: Icons.grid_view, label: 'Bestiaire'),
          NavItem(icon: Icons.camera_alt, label: 'Capturer'),
          NavItem(icon: Icons.person, label: 'Profil'),
        ],
      ),
    );
  }
}
