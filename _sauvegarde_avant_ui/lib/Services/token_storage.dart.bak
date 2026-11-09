import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stockage du jeton d'authentification dans le coffre-fort natif du
/// téléphone (Android Keystore / iOS Keychain) — contrairement au
/// cache SQLite classique utilisé ailleurs dans l'app, ce stockage
/// est chiffré au niveau du système d'exploitation, adapté aux
/// données sensibles comme un jeton de connexion.
///
/// Fichier séparé (plutôt que dans auth_service.dart ou api_service.dart)
/// pour que les deux puissent l'utiliser sans dépendre l'un de l'autre.
class TokenStorage {
  static const _storage = FlutterSecureStorage();
  static const _cleToken = "auth_token";
  static const _cleEmail = "auth_email";

  static Future<String?> getToken() => _storage.read(key: _cleToken);

  static Future<String?> getEmail() => _storage.read(key: _cleEmail);

  static Future<void> save({required String token, required String email}) async {
    await _storage.write(key: _cleToken, value: token);
    await _storage.write(key: _cleEmail, value: email);
  }

  static Future<void> clear() async {
    await _storage.delete(key: _cleToken);
    await _storage.delete(key: _cleEmail);
  }
}