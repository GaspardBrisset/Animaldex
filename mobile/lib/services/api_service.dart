import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/animal.dart';
import '../models/collection.dart';
import '../models/user_profile.dart';
import '../models/friend.dart';
import '../models/stats.dart';
import '../models/home.dart';
import '../models/medal.dart';
import 'auth_service.dart';

class IdentificationSuggestion {
  final int taxonId;
  final String name;
  final String scientificName;
  final double score;

  IdentificationSuggestion({
    required this.taxonId,
    required this.name,
    required this.scientificName,
    required this.score,
  });

  factory IdentificationSuggestion.fromJson(Map<String, dynamic> json) {
    return IdentificationSuggestion(
      taxonId: json['taxonId'] as int,
      name: json['name'] as String,
      scientificName: json['scientificName'] as String,
      score: (json['score'] as num).toDouble(),
    );
  }
}

class ApiService {
  // À adapter selon ton environnement (émulateur Android = 10.0.2.2, appareil réel = IP locale du PC)
  static const String baseUrl = 'http://localhost:3000/api';

  final AuthService _authService = AuthService();

  Future<Map<String, String>> _headers({bool json = true}) async {
    final token = await _authService.getToken();
    return {
      if (json) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Une page d'animaux, avec filtres appliqués côté serveur.
  /// [owned] : 'all', 'owned' ou 'missing'. [query] ne trouve que les animaux découverts.
  Future<AnimalPage> fetchAnimalsPage({
    required String countryCode,
    String? category,
    bool offCatalog = false,
    String owned = 'all',
    String query = '',
    int page = 1,
    int limit = 60,
  }) async {
    final uri = Uri.parse('$baseUrl/animals').replace(queryParameters: {
      'country': countryCode,
      if (category != null) 'category': category,
      if (offCatalog) 'scope': 'offcatalog',
      'owned': owned,
      if (query.trim().isNotEmpty) 'q': query.trim(),
      'page': '$page',
      'limit': '$limit',
    });

    final response = await http.get(uri, headers: await _headers());

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement des animaux (${response.statusCode})');
    }

    return AnimalPage.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Compteurs par catégorie (onglets + progression globale).
  Future<CollectionSummary> fetchSummary(String countryCode) async {
    final response = await http.get(
      Uri.parse('$baseUrl/animals/summary?country=$countryCode'),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement du bestiaire (${response.statusCode})');
    }

    return CollectionSummary.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }


  /// Envoie une photo au backend pour identification de l'espèce.
  /// La photo est passée en octets (et non en fichier) pour fonctionner aussi sur le web.
  Future<List<IdentificationSuggestion>> identifyAnimal(Uint8List photo) async {
    final token = await _authService.getToken();
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/identify'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(http.MultipartFile.fromBytes('photo', photo, filename: 'photo.jpg'));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      throw Exception('Erreur lors de l\'identification (${response.statusCode})');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final List<dynamic> suggestionsJson = data['suggestions'] as List<dynamic>;

    return suggestionsJson
        .map((json) => IdentificationSuggestion.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  /// Enregistre la capture et renvoie l'animal + la récompense XP (le serveur l'ajoute "hors catalogue"
  /// s'il n'est pas dans le catalogue du pays). Lève une erreur au message lisible.
  Future<({Animal animal, CaptureReward reward})> capture({
    required int animalId,
    required String country,
    Uint8List? photo,
  }) async {
    final token = await _authService.getToken();
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/captures'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.fields['animalId'] = animalId.toString();
    request.fields['country'] = country;
    if (photo != null) {
      request.files.add(http.MultipartFile.fromBytes('photo', photo, filename: 'photo.jpg'));
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 201) {
      throw Exception(body['error'] ?? 'Erreur lors de la capture (${response.statusCode})');
    }

    final reward = CaptureReward.fromJson(body['reward'] as Map<String, dynamic>);
    final animal = Animal.fromJson(body['species'] as Map<String, dynamic>, captured: true);
    return (animal: animal, reward: reward);
  }

  Future<UserProfile> fetchProfile() async {
    final response = await http.get(Uri.parse('$baseUrl/profile'), headers: await _headers());

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement du profil (${response.statusCode})');
    }

    return UserProfile.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<UserProfile> updateProfile({
    required String username,
    String? country,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: await _headers(),
      body: jsonEncode({'username': username, 'country': country}),
    );

    if (response.statusCode != 200) {
      throw Exception('Erreur lors de la mise à jour du profil (${response.statusCode})');
    }

    return UserProfile.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Change la langue des noms d'animaux.
  Future<UserProfile> updateLanguage(String language) async {
    final response = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: await _headers(),
      body: jsonEncode({'language': language}),
    );

    if (response.statusCode != 200) {
      throw Exception('Impossible de changer la langue (${response.statusCode})');
    }

    return UserProfile.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Envoie une nouvelle photo de profil (octets, compatible web et mobile).
  Future<UserProfile> uploadAvatar(List<int> bytes, String filename) async {
    final token = await _authService.getToken();
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/profile/avatar'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(http.MultipartFile.fromBytes('avatar', bytes, filename: filename));

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode != 200) {
      throw Exception('Erreur lors de l\'envoi de la photo (${response.statusCode})');
    }

    return UserProfile.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Pays proposés dans le Bestiaire : la France, plus ceux dont le catalogue contient
  /// une espèce déjà capturée. Avec [all] : tous les pays qui ont un catalogue.
  Future<List<Country>> fetchCountries({bool all = false}) async {
    final response = await http.get(
      Uri.parse('$baseUrl/countries${all ? '?all=true' : ''}'),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement des pays (${response.statusCode})');
    }

    final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
    return data.map((json) => Country.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<UserStats> fetchStats() async {
    final response = await http.get(Uri.parse('$baseUrl/stats'), headers: await _headers());

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement des statistiques (${response.statusCode})');
    }

    return UserStats.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Toutes les captures, de la plus récente à la plus ancienne.
  Future<List<HistoryEntry>> fetchCaptureHistory() async {
    final response = await http.get(Uri.parse('$baseUrl/captures'), headers: await _headers());

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement de l\'historique (${response.statusCode})');
    }

    final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
    return data.map((raw) {
      final json = raw as Map<String, dynamic>;
      final hasPhoto = json['photoMimeType'] != null;
      return HistoryEntry(
        animal: Animal.fromJson(
          json['species'] as Map<String, dynamic>,
          captured: true,
          userPhotoUrl: hasPhoto ? '$baseUrl/captures/${json['id']}/photo' : null,
        ),
        capturedAt: DateTime.parse(json['capturedAt'] as String).toLocal(),
      );
    }).toList();
  }

  Future<HomeData> fetchHome() async {
    final response = await http.get(Uri.parse('$baseUrl/home'), headers: await _headers());

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement de l\'accueil (${response.statusCode})');
    }

    return HomeData.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<AchievementsData> fetchAchievements() async {
    final response = await http.get(Uri.parse('$baseUrl/home/achievements'), headers: await _headers());

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement des succès (${response.statusCode})');
    }

    return AchievementsData.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    final response = await http.put(
      Uri.parse('$baseUrl/profile/password'),
      headers: await _headers(),
      body: jsonEncode({'currentPassword': currentPassword, 'newPassword': newPassword}),
    );

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['error'] ?? 'Impossible de changer le mot de passe');
    }
  }

  /// Supprime définitivement le compte (mot de passe requis).
  Future<void> deleteAccount(String password) async {
    final request = http.Request('DELETE', Uri.parse('$baseUrl/profile'));
    request.headers.addAll(await _headers());
    request.body = jsonEncode({'password': password});
    final response = await http.Response.fromStream(await request.send());

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['error'] ?? 'Impossible de supprimer le compte');
    }
  }

  Future<FriendComparison> fetchFriendComparison(int friendId) async {
    final response = await http.get(Uri.parse('$baseUrl/stats/friend/$friendId'), headers: await _headers());

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement des statistiques (${response.statusCode})');
    }

    return FriendComparison.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<List<Medal>> fetchMedals() async {
    final response = await http.get(Uri.parse('$baseUrl/medals'), headers: await _headers());

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement des médailles (${response.statusCode})');
    }

    final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
    return data.map((json) => Medal.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<List<Medal>> fetchFriendMedals(int friendId) async {
    final response = await http.get(Uri.parse('$baseUrl/medals/$friendId'), headers: await _headers());

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement des médailles (${response.statusCode})');
    }

    final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
    return data.map((json) => Medal.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<List<Friend>> fetchFriends() async {
    final response = await http.get(Uri.parse('$baseUrl/friends'), headers: await _headers());

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement des amis (${response.statusCode})');
    }

    final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
    return data.map((json) => Friend.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<Friend> addFriend(String friendCode) async {
    final response = await http.post(
      Uri.parse('$baseUrl/friends'),
      headers: await _headers(),
      body: jsonEncode({'friendCode': friendCode}),
    );

    if (response.statusCode != 201) {
      throw Exception('Erreur lors de l\'ajout de l\'ami (${response.statusCode})');
    }

    return Friend.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  /// Cherche un utilisateur par son code ami, sans créer de relation d'amitié.
  Future<UserSearchResult> searchUserByCode(String code) async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/search?code=$code'),
      headers: await _headers(),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200) {
      throw Exception(data['error'] ?? 'Erreur lors de la recherche');
    }

    return UserSearchResult.fromJson(data);
  }
}
