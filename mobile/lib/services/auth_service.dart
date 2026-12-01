import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  static const String baseUrl = 'http://localhost:3000/api';
  static const _tokenKey = 'auth_token';

  final _storage = const FlutterSecureStorage();

  Future<String?> getToken() => _storage.read(key: _tokenKey);

  Future<bool> isLoggedIn() async => (await getToken()) != null;

  Future<void> logout() => _storage.delete(key: _tokenKey);

  Future<void> register({
    required String email,
    required String password,
    required String username,
    String language = 'fr',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password, 'username': username, 'language': language}),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 201) {
      throw Exception(data['error'] ?? 'Erreur lors de l\'inscription');
    }

    await _storage.write(key: _tokenKey, value: data['token'] as String);
  }

  /// [identifier] = email ou pseudo.
  Future<void> login({required String identifier, required String password}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'identifier': identifier, 'password': password}),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200) {
      throw Exception(data['error'] ?? 'Erreur lors de la connexion');
    }

    await _storage.write(key: _tokenKey, value: data['token'] as String);
  }
}
