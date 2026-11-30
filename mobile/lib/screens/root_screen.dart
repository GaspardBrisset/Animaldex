import 'package:flutter/material.dart';
import '../widgets/animated_bottom_nav.dart';
import 'home_screen.dart';
import 'collection_screen.dart';
import 'camera_screen.dart';
import 'profile_screen.dart';
import 'friends_screen.dart';
import 'onboarding_screen.dart';
import '../services/onboarding_service.dart';
import '../utils/page_transitions.dart';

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
  // Onglets : 0 = Accueil, 1 = Bestiaire (par défaut), 2 = Capturer, 3 = Amis, 4 = Profil.
  // Pour démarrer sur l'accueil, mettre 0.
  static const int _homeTab = 0;
  static const int _bestiaryTab = 1;
  static const int _captureTab = 2;

  int _selectedIndex = _bestiaryTab;

  late String _countryCode;

  /// Incrémenté à chaque retour sur le Bestiaire pour qu'il se recharge
  /// (une capture a pu être faite entre-temps).
  int _bestiaryRefresh = 0;

  /// Idem pour l'accueil (niveau, quête et série changent après une capture).
  int _homeRefresh = 0;

  @override
  void initState() {
    super.initState();
    _countryCode = widget.countryCode;
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowOnboarding());
  }

  /// Première utilisation : on affiche l'aide de bienvenue une seule fois.
  Future<void> _maybeShowOnboarding() async {
    if (await OnboardingService.isDone() || !mounted) return;
    await Navigator.push(context, fadeScaleRoute(const OnboardingScreen()));
  }

  void _changeCountry(String newCountryCode) {
    setState(() => _countryCode = newCountryCode);
  }

  void _selectTab(int index) {
    setState(() {
      if (index == _bestiaryTab && _selectedIndex != _bestiaryTab) _bestiaryRefresh++;
      if (index == _homeTab && _selectedIndex != _homeTab) _homeRefresh++;
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomeScreen(
            refreshToken: _homeRefresh,
            onGoCapture: () => _selectTab(_captureTab),
            onGoBestiary: () => _selectTab(_bestiaryTab),
          ),
          CollectionScreen(
            countryCode: _countryCode,
            onCountryChanged: _changeCountry,
            refreshToken: _bestiaryRefresh,
          ),
          CameraScreen(countryCode: _countryCode),
          const FriendsScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: AnimatedBottomNav(
        currentIndex: _selectedIndex,
        onTap: _selectTab,
        items: const [
          NavItem(icon: Icons.home_rounded, label: 'Accueil'),
          NavItem(icon: Icons.grid_view, label: 'Bestiaire'),
          NavItem(icon: Icons.camera_alt, label: 'Capturer'),
          NavItem(icon: Icons.group_rounded, label: 'Amis'),
          NavItem(icon: Icons.person, label: 'Profil'),
        ],
      ),
    );
  }
}
