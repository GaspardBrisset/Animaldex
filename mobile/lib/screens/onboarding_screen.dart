import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/onboarding_service.dart';
import '../theme/app_theme.dart';

class _Slide {
  final IconData icon;
  final Color color;
  final String title;
  final String text;
  final Widget? extra;

  const _Slide({required this.icon, required this.color, required this.title, required this.text, this.extra});
}

/// Aide de bienvenue en 5 écrans : capture, bestiaire, raretés, niveaux, amis.
/// Affichée au premier lancement, puis accessible depuis les réglages.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  static final List<_Slide> _slides = [
    const _Slide(
      icon: Icons.camera_alt_rounded,
      color: kAccent,
      title: 'Capture les animaux',
      text: 'Prends en photo un vrai animal. L\'app l\'identifie, tu confirmes, '
          'et il rejoint ton bestiaire.',
    ),
    const _Slide(
      icon: Icons.grid_view_rounded,
      color: kAccentAlt,
      title: 'Complète ton bestiaire',
      text: 'Les cases pâles sont des animaux à découvrir. Chaque pays a son catalogue : '
          'à 25, 50, 75 et 100 %, tu gagnes une médaille.',
    ),
    _Slide(
      icon: Icons.diamond_rounded,
      color: kGold,
      title: 'Des raretés',
      text: 'Les diamants indiquent la rareté : plus un animal est rarement observé, '
          'plus il en a. Les légendaires brillent !',
      extra: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final key in const ['common', 'uncommon', 'rare', 'legendary'])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                children: [
                  Row(children: [
                    for (var i = 0; i < rarityOf(key).stars; i++)
                      Icon(Icons.diamond_rounded, size: 12, color: rarityOf(key).color),
                  ]),
                  const SizedBox(height: 4),
                  Text(rarityOf(key).label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                ],
              ),
            ),
        ],
      ),
    ),
    const _Slide(
      icon: Icons.trending_up_rounded,
      color: kGold,
      title: 'Monte en niveau',
      text: 'Chaque capture rapporte de l\'XP, davantage pour les animaux rares. '
          'Débloque des titres, relève la quête du jour et garde ta série de jours.',
    ),
    const _Slide(
      icon: Icons.group_rounded,
      color: kAccent,
      title: 'Joue avec tes amis',
      text: 'Partage ton code ami (dans l\'onglet Profil), ajoute celui des autres '
          'et compare vos bestiaires.',
    ),
  ];

  Future<void> _finish() async {
    await OnboardingService.markDone();
    if (mounted) Navigator.pop(context);
  }

  void _next() {
    if (_page == _slides.length - 1) {
      _finish();
    } else {
      _controller.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _slides.length - 1;

    return Scaffold(
      body: GameBackground(
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _finish,
                  child: Text(last ? '' : 'Passer', style: const TextStyle(color: Colors.white54)),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, i) {
                    final s = _slides[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: s.color.withValues(alpha: 0.15),
                              border: Border.all(color: s.color, width: 3),
                              boxShadow: [BoxShadow(color: s.color.withValues(alpha: 0.35), blurRadius: 24)],
                            ),
                            child: Icon(s.icon, size: 56, color: s.color),
                          ).animate(key: ValueKey(i)).scale(
                                begin: const Offset(0.7, 0.7),
                                duration: 450.ms,
                                curve: Curves.elasticOut,
                              ),
                          const SizedBox(height: 28),
                          Text(s.title, style: gameHeading(size: 28), textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          Text(
                            s.text,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.4),
                          ),
                          if (s.extra != null) ...[const SizedBox(height: 18), s.extra!],
                        ],
                      ),
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page ? kAccent : Colors.white24,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _next,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kAccent,
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(last ? 'C\'est parti !' : 'Suivant', style: gameHeading(size: 17, color: Colors.black87)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
