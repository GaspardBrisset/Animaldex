import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/user_profile.dart';
import '../models/friend.dart';
import '../models/stats.dart';
import '../models/medal.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../utils/page_transitions.dart';
import '../utils/friend_phrases.dart';
import '../utils/country_names.dart';
import 'login_screen.dart';
import 'friend_medals_screen.dart';
import 'friend_stats_screen.dart';
import 'settings_screen.dart';
import 'achievements_screen.dart';
import '../widgets/level_card.dart';
import '../widgets/medal_badge.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('Profil'),
        backgroundColor: const Color(0xFF1E1E1E),
      ),
      body: const _MeTab(),
    );
  }
}

class _MeTab extends StatefulWidget {
  const _MeTab();

  @override
  State<_MeTab> createState() => _MeTabState();
}

class _MeTabState extends State<_MeTab> {
  final ApiService _apiService = ApiService();
  final _usernameController = TextEditingController();
  final _picker = ImagePicker();

  UserProfile? _profile;
  UserStats? _stats;
  List<Medal> _medals = [];
  List<Country> _countries = [];
  String? _selectedCountry;
  bool _loading = true;
  bool _saving = false;
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        _apiService.fetchProfile(),
        _apiService.fetchStats(),
        _apiService.fetchCountries(all: true),
        _apiService.fetchMedals(),
      ]);

      final profile = results[0] as UserProfile;
      setState(() {
        _profile = profile;
        _stats = results[1] as UserStats;
        _countries = results[2] as List<Country>;
        _medals = results[3] as List<Medal>;
        _usernameController.text = profile.username;
        _selectedCountry = profile.country;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final updated = await _apiService.updateProfile(
        username: _usernameController.text.trim(),
        country: _selectedCountry,
      );
      setState(() => _profile = updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil mis à jour')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Ouvre la galerie, envoie la photo choisie et met à jour l'avatar affiché.
  Future<void> _changeAvatar() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1024);
      if (picked == null) return; // annulé

      setState(() => _uploadingAvatar = true);
      final updated = await _apiService.uploadAvatar(await picked.readAsBytes(), picked.name);
      if (mounted) setState(() => _profile = updated);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : ${e.toString().replaceFirst('Exception: ', '')}')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              tooltip: 'Réglages',
              onPressed: () => Navigator.push(context, fadeScaleRoute(const SettingsScreen())),
              icon: const Icon(Icons.settings_rounded, color: Colors.white70),
            ),
          ),
          Center(
            child: GestureDetector(
              onTap: _uploadingAvatar ? null : _changeAvatar,
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 52,
                    backgroundColor: Colors.grey.shade800,
                    backgroundImage: _profile?.avatarUrl != null
                        ? NetworkImage(_profile!.avatarUrl!)
                        : null,
                    child: _uploadingAvatar
                        ? const CircularProgressIndicator(strokeWidth: 3)
                        : (_profile?.avatarUrl == null
                            ? const Icon(Icons.person, size: 52, color: Colors.white38)
                            : null),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF121212), width: 3),
                      ),
                      child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Touche la photo pour la changer',
              style: TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Pseudo', style: TextStyle(color: Colors.white54)),
          const SizedBox(height: 6),
          TextField(
            controller: _usernameController,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration(),
          ),
          const SizedBox(height: 16),
          const Text('Pays principal', style: TextStyle(color: Colors.white54)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _selectedCountry,
            dropdownColor: const Color(0xFF1E1E1E),
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration(),
            hint: const Text('Choisir un pays', style: TextStyle(color: Colors.white38)),
            items: _countries
                .map((c) => DropdownMenuItem(value: c.code, child: Text(c.name)))
                .toList(),
            onChanged: (value) => setState(() => _selectedCountry = value),
          ),
          const SizedBox(height: 24),
          if (_stats?.progress != null) ...[
            LevelCard(progress: _stats!.progress!),
            const SizedBox(height: 16),
          ],
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context, fadeScaleRoute(const AchievementsScreen())),
            icon: const Icon(Icons.emoji_events_rounded, color: kGold),
            label: const Text('Mes succès', style: TextStyle(color: kGold)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: kGold.withValues(alpha: 0.6)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
          const SizedBox(height: 16),
          if (_stats != null) _buildStatsCard(),
          if (_medals.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text('Mes médailles', style: TextStyle(color: Colors.white54, fontSize: 12)),
            const SizedBox(height: 10),
            SizedBox(
              height: 130,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _medals.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) => MedalBadge(medal: _medals[index]),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (_profile != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.qr_code, color: Colors.green),
                  const SizedBox(width: 10),
                  Text(
                    'Code ami : ${_profile!.friendCode}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(_saving ? 'Sauvegarde...' : 'Enregistrer'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () async {
              await AuthService().logout();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  fadeScaleRoute(const LoginScreen()),
                  (route) => false,
                );
              }
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.redAccent),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text('Se déconnecter', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: const Color(0xFF1E1E1E),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  Widget _buildStatsCard() {
    final stats = _stats!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events, color: Colors.green),
              const SizedBox(width: 10),
              Text(
                '${stats.totalCaptured} animaux capturés au total',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          if (stats.byCountry.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(color: Colors.white12),
            const SizedBox(height: 8),
            const Text('Par pays', style: TextStyle(color: Colors.white54, fontSize: 12)),
            const SizedBox(height: 6),
            ...stats.byCountry.map(
              (stat) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(countryName(stat.country), style: const TextStyle(color: Colors.white70)),
                    Text('${stat.count}', style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
