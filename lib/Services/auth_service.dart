import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_service.dart';
import 'token_storage.dart';

/// Gère l'inscription, la connexion et la déconnexion — le jeton
/// est stocké via TokenStorage (coffre-fort natif du téléphone), pas
/// le cache SQLite classique utilisé ailleurs dans l'app.
class AuthService {
  static Future<String?> getToken() => TokenStorage.getToken();

  static Future<String?> getEmail() => TokenStorage.getEmail();

  static Future<bool> estConnecte() async {
    return (await getToken()) != null;
  }

  /// Ne stocke plus de jeton ici : le compte est désactivé tant que
  /// l'email n'est pas confirmé, donc l'inscription ne renvoie plus
  /// de jeton immédiatement — juste une confirmation que l'email de
  /// validation a été envoyé.
  static Future<void> inscription({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse("$baseUrl/auth/inscription/");
    final response = await http
        .post(
          uri,
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({"email": email, "password": password}),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 201) {
      throw Exception(data["erreur"] ?? "Erreur inconnue (${response.statusCode})");
    }
  }

  static Future<void> connexion({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse("$baseUrl/auth/connexion/");
    final response = await http
        .post(
          uri,
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({"email": email, "password": password}),
        )
        .timeout(const Duration(seconds: 10));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) {
      await TokenStorage.save(
        token: data["token"] as String,
        email: data["email"] as String,
      );
    } else {
      throw Exception(data["erreur"] ?? "Erreur inconnue (${response.statusCode})");
    }
  }

  /// Invalide le jeton côté serveur (pas juste un nettoyage local) —
  /// si l'appel échoue (pas de réseau par exemple), on efface quand
  /// même la copie locale : l'élève doit pouvoir se déconnecter de
  /// CET appareil même hors ligne, le jeton restera simplement valide
  /// côté serveur jusqu'à la prochaine tentative de déconnexion en ligne.
  static Future<void> deconnexion() async {
    try {
      final token = await TokenStorage.getToken();
      if (token != null) {
        final uri = Uri.parse("$baseUrl/auth/deconnexion/");
        await http
            .post(uri, headers: {"Authorization": "Token $token"})
            .timeout(const Duration(seconds: 8));
      }
    } catch (_) {
      // Silencieux volontairement — voir docstring.
    } finally {
      await TokenStorage.clear();
    }
  }
}