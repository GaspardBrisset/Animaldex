import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../utils/languages.dart';
import '../utils/page_transitions.dart';
import 'login_screen.dart';
import 'onboarding_screen.dart';

/// Réglages : mot de passe, déconnexion, suppression du compte, à propos.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _goToLogin(BuildContext context) async {
    Navigator.pushAndRemoveUntil(context, fadeScaleRoute(const LoginScreen()), (route) => false);
  }

  Future<void> _logout(BuildContext context) async {
    await AuthService().logout();
    if (context.mounted) await _goToLogin(context);
  }

  Future<void> _changeLanguage(BuildContext context) async {
    final api = ApiService();
    final String current;
    try {
      current = (await api.fetchProfile()).language;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Impossible de charger ton profil')));
      }
      return;
    }
    if (!context.mounted) return;

    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: kSurface,
        title: Text('Langue des noms d\'animaux', style: gameHeading(size: 18)),
        children: [
          for (final entry in kLanguages.entries)
            ListTile(
              title: Text(entry.value),
              trailing: entry.key == current ? const Icon(Icons.check_rounded, color: kAccent) : null,
              onTap: () => Navigator.pop(ctx, entry.key),
            ),
        ],
      ),
    );

    if (chosen == null || chosen == current) return;

    try {
      await api.updateLanguage(chosen);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Noms en ${languageLabel(chosen)} : visibles au prochain chargement des listes')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _changePassword(BuildContext context) async {
    final current = TextEditingController();
    final next = TextEditingController();
    String? error;
    var saving = false;

    final done = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: kSurface,
          title: Text('Changer le mot de passe', style: gameHeading(size: 18)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: current,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Mot de passe actuel'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: next,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Nouveau mot de passe (8 caractères min.)'),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      setState(() {
                        saving = true;
                        error = null;
                      });
                      try {
                        await ApiService().changePassword(currentPassword: current.text, newPassword: next.text);
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setState(() {
                          saving = false;
                          error = e.toString().replaceFirst('Exception: ', '');
                        });
                      }
                    },
              child: Text(saving ? 'Envoi...' : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );

    if (done == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mot de passe modifié')));
    }
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final password = TextEditingController();
    String? error;
    var deleting = false;

    final deleted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: kSurface,
          title: Text('Supprimer mon compte', style: gameHeading(size: 18, color: Colors.redAccent)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tes captures, tes photos et tes amitiés seront effacées définitivement. '
                'Cette action est irréversible.',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirme avec ton mot de passe'),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: deleting
                  ? null
                  : () async {
                      setState(() {
                        deleting = true;
                        error = null;
                      });
                      try {
                        await ApiService().deleteAccount(password.text);
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setState(() {
                          deleting = false;
                          error = e.toString().replaceFirst('Exception: ', '');
                        });
                      }
                    },
              child: Text(deleting ? 'Suppression...' : 'Supprimer'),
            ),
          ],
        ),
      ),
    );

    if (deleted == true) {
      await AuthService().logout();
      if (context.mounted) await _goToLogin(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GameBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  ),
                  Text('Réglages', style: gameHeading(size: 28)),
                ],
              ),
              const SizedBox(height: 8),
              _Group(title: 'Préférences', children: [
                _Item(
                  icon: Icons.translate_rounded,
                  label: 'Langue des noms d\'animaux',
                  onTap: () => _changeLanguage(context),
                ),
              ]),
              _Group(title: 'Compte', children: [
                _Item(
                  icon: Icons.lock_outline_rounded,
                  label: 'Changer le mot de passe',
                  onTap: () => _changePassword(context),
                ),
                _Item(
                  icon: Icons.logout_rounded,
                  label: 'Se déconnecter',
                  onTap: () => _logout(context),
                ),
              ]),
              _Group(title: 'Données', children: [
                _Item(
                  icon: Icons.delete_forever_rounded,
                  label: 'Supprimer mon compte',
                  color: Colors.redAccent,
                  onTap: () => _deleteAccount(context),
                ),
              ]),
              _Group(title: 'Aide', children: [
                _Item(
                  icon: Icons.help_outline_rounded,
                  label: 'Revoir le guide de bienvenue',
                  onTap: () => Navigator.push(context, fadeScaleRoute(const OnboardingScreen())),
                ),
              ]),
              const _Group(title: 'À propos', children: [
                _Item(icon: Icons.info_outline_rounded, label: 'Bestiaire', trailing: 'Version 0.1'),
                _Item(icon: Icons.public_rounded, label: 'Données des espèces', trailing: 'iNaturalist'),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Group({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 16, 0, 8),
          child: Text(title, style: gameHeading(size: 14, color: Colors.white54)),
        ),
        Container(
          decoration: BoxDecoration(
            color: kSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kSurfaceBorder),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? trailing;
  final Color color;
  final VoidCallback? onTap;

  const _Item({
    required this.icon,
    required this.label,
    this.trailing,
    this.color = Colors.white,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color == Colors.white ? kAccent : color),
      title: Text(label, style: TextStyle(color: color)),
      trailing: trailing != null
          ? Text(trailing!, style: const TextStyle(color: Colors.white54, fontSize: 13))
          : (onTap != null ? const Icon(Icons.chevron_right_rounded, color: Colors.white38) : null),
    );
  }
}
