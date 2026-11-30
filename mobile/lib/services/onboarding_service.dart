import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Retient (sur cet appareil) si le joueur a déjà vu l'aide de bienvenue.
class OnboardingService {
  static const _key = 'onboarding_done';
  static const _storage = FlutterSecureStorage();

  static Future<bool> isDone() async {
    try {
      return (await _storage.read(key: _key)) == '1';
    } catch (_) {
      return true; // en cas de souci de stockage, on ne bloque pas le joueur
    }
  }

  static Future<void> markDone() async {
    try {
      await _storage.write(key: _key, value: '1');
    } catch (_) {}
  }
}
