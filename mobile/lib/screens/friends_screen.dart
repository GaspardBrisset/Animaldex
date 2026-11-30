import 'package:flutter/material.dart';
import '../models/friend.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/page_transitions.dart';
import '../utils/friend_phrases.dart';
import 'friend_stats_screen.dart';

/// Onglet Amis : recherche par code ami, liste des amis, accès à leur fiche.
class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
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
    return Scaffold(
      body: GameBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Amis', style: gameHeading(size: 32)),
                ),
              ),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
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
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.group_add_rounded, size: 48, color: kAccent),
                        const SizedBox(height: 12),
                        Text('Invite tes premiers amis', style: gameHeading(size: 18)),
                        const SizedBox(height: 6),
                        const Text(
                          'Entre le code ami d\'un joueur dans la barre de recherche ci-dessus. '
                          'Ton propre code est dans l\'onglet Profil.',
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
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
                          // Droite : bouton pour voir le profil (stats + médailles) de l'ami
                          IconButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                fadeScaleRoute(
                                  FriendStatsScreen(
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
