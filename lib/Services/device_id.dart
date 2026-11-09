import 'dart:math';
import 'local_cache.dart';

/// Identifiant d'appareil provisoire, généré une seule fois au
/// premier lancement de l'app et persisté dans le cache local.
///
/// Sert de "identité" pour le quota IA (voir Django InteractionIA)
/// tant que l'authentification élève n'existe pas encore — une fois
/// l'auth en place, ce mécanisme pourra être remplacé par le vrai
/// identifiant de l'utilisateur connecté.
class DeviceId {
  static const _cacheKey = "device_id";
  static String? _cached;

  static Future<String> get() async {
    if (_cached != null) return _cached!;

    final existing = await LocalCache.load(_cacheKey);
    if (existing is String && existing.isNotEmpty) {
      _cached = existing;
      return existing;
    }

    final generated = _generate();
    await LocalCache.save(_cacheKey, generated);
    _cached = generated;
    return generated;
  }

  static String _generate() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}