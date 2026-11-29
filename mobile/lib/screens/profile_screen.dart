import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/user_profile.dart';
import '../models/friend.dart';
import '../models/stats.dart';
import '../models/medal.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../utils/page_transitions.dart';
import '../utils/friend_phrases.dart';
import '../utils/country_names.dart';
import 'login_screen.dart';
import 'friend_medals_screen.dart';
import '../widgets/medal_badge.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text('Profil'),
        backgroundColor: const Color(0xFF1E1E1E),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.green,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white38,
          tabs: const [
            Tab(text: 'Moi', icon: Icon(Icons.person)),
            Tab(text: 'Amis', icon: Icon(Icons.group)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _MeTab(),
          _FriendsTab(),
        ],
      ),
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

class _FriendsTab extends StatefulWidget {
  const _FriendsTab();

  @override
  State<_FriendsTab> createState() => _FriendsTabState();
}

class _FriendsTabState extends State<_FriendsTab> {
  final ApiService _apiService = ApiService();
  final _codeController = TextEditingController();

  List<Friend> _friends = [];
  bool _loading = true;
  bool _searching = false;
  bool _adding = false;
  UserSearchResult? _searchResult;
  String? _searchError;

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  Future<void> _loadFriends() async {
    try {
      final friends = await _apiService.fetchFriends();
      setState(() {
        _friends = friends;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _search() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) return;

    setState(() {
      _searching = true;
      _searchError = null;
      _searchResult = null;
    });

    try {
      final result = await _apiService.searchUserByCode(code);
      setState(() => _searchResult = result);
    } catch (e) {
      setState(() => _searchError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _confirmAdd() async {
    if (_searchResult == null) return;

    setState(() => _adding = true);
    try {
      final friend = await _apiService.addFriend(_searchResult!.friendCode);
      setState(() {
        _friends.add(friend);
        _searchResult = null;
        _codeController.clear();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Code ami (ex: ABC123)',
                    hintStyle: const TextStyle(color: Colors.white38),
                    prefixIcon: const Icon(Icons.search, color: Colors.white38),
                    filled: true,
                    fillColor: const Color(0xFF1E1E1E),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                  onSubmitted: (_) => _search(),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _searching ? null : _search,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child: _searching
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.search),
              ),
            ],
          ),
        ),
        if (_searchError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(_searchError!, style: const TextStyle(color: Colors.redAccent)),
          ),
        if (_searchResult != null) _buildSearchResultCard(),
        const Divider(color: Colors.white12, height: 24),
        Expanded(
          child: _friends.isEmpty
              ? const Center(
                  child: Text(
                    'Aucun ami pour l\'instant.\nCherche un code ami pour commencer !',
                    style: TextStyle(color: Colors.white38),
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _friends.length,
                  separatorBuilder: (_, __) => const Divider(color: Colors.white12),
                  itemBuilder: (context, index) {
                    final friend = _friends[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Gauche : photo de l'animal trouvé + nom de l'ami
                          Column(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: Colors.grey.shade800,
                                backgroundImage: friend.avatarUrl != null
                                    ? NetworkImage(friend.avatarUrl!)
                                    : null,
                                child: friend.avatarUrl == null
                                    ? const Icon(Icons.person, color: Colors.white38)
                                    : null,
                              ),
                              const SizedBox(height: 4),
                              SizedBox(
                                width: 70,
                                child: Text(
                                  friend.username,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          // Centre : la petite phrase sur sa dernière découverte
                          Expanded(
                            child: Text(
                              friendDiscoveryPhrase(
                                username: friend.username,
                                latestAnimalName: friend.latestAnimalName,
                                seed: friend.id,
                              ),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontStyle: FontStyle.italic,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          // Droite : bouton pour voir le profil (médailles) de l'ami
                          IconButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                fadeScaleRoute(
                                  FriendMedalsScreen(
                                    friendId: friend.id,
                                    friendUsername: friend.username,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.arrow_forward_ios, color: Colors.white38, size: 16),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSearchResultCard() {
    final result = _searchResult!;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade400),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.grey.shade800,
            backgroundImage: result.avatarUrl != null ? NetworkImage(result.avatarUrl!) : null,
            child: result.avatarUrl == null
                ? const Icon(Icons.person, color: Colors.white38)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(result.username, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                Text('Code : ${result.friendCode}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          if (result.alreadyFriend)
            const Text('Déjà ami', style: TextStyle(color: Colors.white38))
          else
            ElevatedButton(
              onPressed: _adding ? null : _confirmAdd,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: Text(_adding ? '...' : 'Ajouter'),
            ),
        ],
      ),
    );
  }
}
