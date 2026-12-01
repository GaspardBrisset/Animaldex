import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Identité "jeu vidéo" (façon Pokédex / Pokémon Home) : fond nuit,
/// surfaces bleutées, accents vifs et une couleur par catégorie d'animal.

const Color kBgTop = Color(0xFF1A2447);
const Color kBgBottom = Color(0xFF070A14);
const Color kSurface = Color(0xFF18213B);
const Color kSurfaceBorder = Color(0xFF2C3860);
const Color kAccent = Color(0xFF4DE1C1); // turquoise "Home"
const Color kAccentAlt = Color(0xFF5B8CFF);
const Color kGold = Color(0xFFFFC857);

const Map<String, Color> kCategoryColors = {
  'mammal': Color(0xFFE0A458),
  'bird': Color(0xFF4DD0E1),
  'reptile': Color(0xFF66BB6A),
  'amphibian': Color(0xFF26A69A),
  'fish': Color(0xFF7986CB),
  'insect': Color(0xFFCDDC39),
  'arachnid': Color(0xFFB388FF),
  'mollusk': Color(0xFFF06292),
};

const Map<String, IconData> kCategoryIcons = {
  'mammal': Icons.pets,
  'bird': Icons.flutter_dash,
  'reptile': Icons.eco,
  'amphibian': Icons.water_drop,
  'fish': Icons.set_meal,
  'insect': Icons.bug_report,
  'arachnid': Icons.pest_control,
  'mollusk': Icons.blur_circular,
};

Color categoryColor(String category) => kCategoryColors[category] ?? kAccentAlt;
IconData categoryIcon(String category) => kCategoryIcons[category] ?? Icons.pets;

/// Police ronde et épaisse pour les titres, à réutiliser partout.
TextStyle gameHeading({
  double size = 22,
  Color color = Colors.white,
  FontWeight weight = FontWeight.w700,
}) {
  return GoogleFonts.baloo2(fontSize: size, fontWeight: weight, color: color);
}

/// Fond dégradé nuit + halos lumineux, derrière les écrans principaux.
class GameBackground extends StatelessWidget {
  final Widget child;
  const GameBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kBgTop, kBgBottom],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -70,
            child: _Glow(color: kAccent.withValues(alpha: 0.18), size: 260),
          ),
          Positioned(
            top: 220,
            left: -110,
            child: _Glow(color: kAccentAlt.withValues(alpha: 0.14), size: 260),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  final Color color;
  final double size;
  const _Glow({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, Colors.transparent]),
        ),
      ),
    );
  }
}

ThemeData buildAppTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  final textTheme = GoogleFonts.nunitoTextTheme(base.textTheme).copyWith(
    titleLarge: gameHeading(size: 22),
    titleMedium: gameHeading(size: 18),
    headlineSmall: gameHeading(size: 26),
  );

  return base.copyWith(
    scaffoldBackgroundColor: kBgBottom,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kAccent,
      brightness: Brightness.dark,
    ).copyWith(secondary: kGold),
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: gameHeading(size: 22),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: kSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

// ---- Raretés ----------------------------------------------------------------
class Rarity {
  final String label;
  final Color color;
  final int stars;
  const Rarity(this.label, this.color, this.stars);
}

const Map<String, Rarity> kRarities = {
  'common': Rarity('Commun', Color(0xFF9AA5C4), 1),
  'uncommon': Rarity('Peu commun', Color(0xFF4DE1C1), 2),
  'rare': Rarity('Rare', Color(0xFFB388FF), 3),
  'legendary': Rarity('Légendaire', kGold, 4),
};

Rarity rarityOf(String key) => kRarities[key] ?? kRarities['common']!;

// ---- Libellés de catégories (français) --------------------------------------
const Map<String, String> kCategoryLabels = {
  'mammal': 'Mammifères',
  'bird': 'Oiseaux',
  'reptile': 'Reptiles',
  'amphibian': 'Amphibiens',
  'fish': 'Poissons',
  'insect': 'Insectes',
  'arachnid': 'Arachnides',
  'mollusk': 'Mollusques',
  'other': 'Autres',
};

String categoryLabel(String category) => kCategoryLabels[category] ?? category;

// ---- Champs et boutons au style jeu ------------------------------------------
InputDecoration gameInputDecoration(String label, {IconData? icon}) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color),
      );

  return InputDecoration(
    labelText: label.isEmpty ? null : label,
    labelStyle: const TextStyle(color: Colors.white54),
    prefixIcon: icon != null ? Icon(icon, color: kAccent, size: 20) : null,
    filled: true,
    fillColor: kSurface,
    border: border(kSurfaceBorder),
    enabledBorder: border(kSurfaceBorder),
    focusedBorder: border(kAccent),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
  );
}

ButtonStyle gamePrimaryButtonStyle({double vertical = 16}) {
  return ElevatedButton.styleFrom(
    backgroundColor: kAccent,
    foregroundColor: Colors.black87,
    padding: EdgeInsets.symmetric(vertical: vertical, horizontal: 20),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    textStyle: gameHeading(size: 16),
  );
}
