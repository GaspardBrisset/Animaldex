import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../utils/languages.dart';
import '../utils/page_transitions.dart';
import 'root_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _authService = AuthService();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String _language = kDefaultLanguage;
  bool _loading = false;
  String? _error;

  Future<void> _signup() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _authService.register(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        username: _usernameController.text.trim(),
        language: _language,
      );

      if (!mounted) return;
      Navigator.pushReplacement(context, fadeScaleRoute(const RootScreen(countryCode: 'FR')));
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GameBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                    ),
                    Text('Créer un compte', style: gameHeading(size: 26)),
                  ],
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _usernameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: gameInputDecoration('Pseudo', icon: Icons.badge_outlined),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: gameInputDecoration('Email', icon: Icons.mail_outline_rounded),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: gameInputDecoration('Mot de passe (8 caractères min.)', icon: Icons.lock_outline_rounded),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _language,
                  dropdownColor: kSurface,
                  style: const TextStyle(color: Colors.white),
                  decoration: gameInputDecoration('Langue des noms d\'animaux', icon: Icons.translate_rounded),
                  items: [
                    for (final entry in kLanguages.entries)
                      DropdownMenuItem(value: entry.key, child: Text(entry.value)),
                  ],
                  onChanged: (value) => setState(() => _language = value ?? kDefaultLanguage),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(_error!, style: const TextStyle(color: Colors.redAccent), textAlign: TextAlign.center),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _loading ? null : _signup,
                  style: gamePrimaryButtonStyle(),
                  child: Text(_loading ? 'Création...' : 'Créer mon compte'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
