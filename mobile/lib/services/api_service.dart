import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/animal.dart';
import '../models/user_profile.dart';
import '../models/friend.dart';
import '../models/stats.dart';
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

  Future<List<Animal>> fetchAnimals(String countryCode) async {
    final response = await http.get(
      Uri.parse('$baseUrl/animals?country=$countryCode'),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement des animaux (${response.statusCode})');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final List<dynamic> animalsJson = data['animals'] as List<dynamic>;

    return animalsJson
        .map((json) => Animal.fromJson(
              json as Map<String, dynamic>,
              captured: json['captured'] as bool? ?? false,
              userPhotoUrl: json['userPhotoUrl'] as String?,
            ))
        .toList();
  }

  /// Envoie une photo au backend pour identification de l'espèce.
  Future<List<IdentificationSuggestion>> identifyAnimal(File photo) async {
    final token = await _authService.getToken();
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/identify'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('photo', photo.path));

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

  Future<void> capture({
    required int animalId,
    required String country,
    File? photo,
  }) async {
    final token = await _authService.getToken();
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/captures'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.fields['animalId'] = animalId.toString();
    request.fields['country'] = country;
    if (photo != null) {
      request.files.add(await http.MultipartFile.fromPath('photo', photo.path));
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 201) {
      throw Exception('Erreur lors de la capture (${response.statusCode})');
    }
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
    required String bio,
    String? country,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: await _headers(),
      body: jsonEncode({'username': username, 'bio': bio, 'country': country}),
    );

    if (response.statusCode != 200) {
      throw Exception('Erreur lors de la mise à jour du profil (${response.statusCode})');
    }

    return UserProfile.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<List<Country>> fetchCountries() async {
    final response = await http.get(Uri.parse('$baseUrl/countries'), headers: await _headers());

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
