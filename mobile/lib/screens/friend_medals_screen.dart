import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../models/medal.dart';
import '../services/api_service.dart';
import '../widgets/medal_badge.dart';

class FriendMedalsScreen extends StatefulWidget {
  final int friendId;
  final String friendUsername;

  const FriendMedalsScreen({super.key, required this.friendId, required this.friendUsername});

  @override
  State<FriendMedalsScreen> createState() => _FriendMedalsScreenState();
}

class _FriendMedalsScreenState extends State<FriendMedalsScreen> {
  final ApiService _apiService = ApiService();
  late Future<List<Medal>> _medalsFuture;

  @override
  void initState() {
    super.initState();
    _medalsFuture = _apiService.fetchFriendMedals(widget.friendId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBgBottom,
      appBar: AppBar(
        title: Text('Médailles de ${widget.friendUsername}'),
        backgroundColor: kSurface,
      ),
      body: FutureBuilder<List<Medal>>(
        future: _medalsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Erreur : ${snapshot.error}', style: const TextStyle(color: Colors.redAccent)),
            );
          }

          final medals = snapshot.data ?? [];

          if (medals.isEmpty) {
            return const Center(
              child: Text('Aucune médaille pour l\'instant.', style: TextStyle(color: Colors.white38)),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.8,
            ),
            itemCount: medals.length,
            itemBuilder: (context, index) => MedalBadge(medal: medals[index]),
          );
        },
      ),
    );
  }
}
