import 'api_service.dart';
import 'local_cache.dart';

/// Enveloppe une donnée avec l'information "vient-elle du réseau ou
/// du cache local ?" — permet aux écrans d'afficher un petit indicateur
/// "Mode hors ligne" quand les données ne sont pas fraîches.
class CachedResult<T> {
  final T data;
  final bool fromCache;

  const CachedResult({required this.data, required this.fromCache});
}

/// Point d'entrée unique pour récupérer des données : tente toujours
/// le réseau en premier (données à jour), et si ça échoue (pas de
/// réseau, timeout...), retombe automatiquement sur la dernière
/// version mise en cache localement. Les écrans n'ont pas besoin de
/// connaître cette logique, ils appellent juste Repository.xxx().
class Repository {
  static Future<CachedResult<List<dynamic>>> getClasses() async {
    const cacheKey = 'classes';
    try {
      final data = await ApiService.fetchClasses();
      await LocalCache.save(cacheKey, data);
      return CachedResult(data: data, fromCache: false);
    } catch (e) {
      final cached = await LocalCache.load(cacheKey);
      if (cached != null) {
        return CachedResult(data: cached as List<dynamic>, fromCache: true);
      }
      rethrow;
    }
  }

  static Future<CachedResult<List<dynamic>>> getSeries() async {
    const cacheKey = 'series';
    try {
      final data = await ApiService.fetchSeries();
      await LocalCache.save(cacheKey, data);
      return CachedResult(data: data, fromCache: false);
    } catch (e) {
      final cached = await LocalCache.load(cacheKey);
      if (cached != null) {
        return CachedResult(data: cached as List<dynamic>, fromCache: true);
      }
      rethrow;
    }
  }

  static Future<CachedResult<List<dynamic>>> getProgramme({
    required int serieId,
    required int classeId,
  }) async {
    final cacheKey = 'programme_${serieId}_$classeId';
    try {
      final data = await ApiService.fetchProgramme(
        serieId: serieId,
        classeId: classeId,
      );
      await LocalCache.save(cacheKey, data);
      return CachedResult(data: data, fromCache: false);
    } catch (e) {
      final cached = await LocalCache.load(cacheKey);
      if (cached != null) {
        return CachedResult(data: cached as List<dynamic>, fromCache: true);
      }
      rethrow;
    }
  }

  static Future<CachedResult<List<dynamic>>> getQuizzes({
    int? matiereId,
    int? serieId,
    int? classeId,
  }) async {
    // Clé de cache distincte par combinaison de filtres, pour ne pas
    // mélanger "tous les quiz" avec "quiz de Maths Terminale C" par ex.
    final cacheKey =
        'quizzes_${matiereId ?? "all"}_${serieId ?? "all"}_${classeId ?? "all"}';
    try {
      final data = await ApiService.fetchQuizzes(
        matiereId: matiereId,
        serieId: serieId,
        classeId: classeId,
      );
      await LocalCache.save(cacheKey, data);
      return CachedResult(data: data, fromCache: false);
    } catch (e) {
      final cached = await LocalCache.load(cacheKey);
      if (cached != null) {
        return CachedResult(data: cached as List<dynamic>, fromCache: true);
      }
      rethrow;
    }
  }

  static Future<CachedResult<Map<String, dynamic>>> getQuizDetail(
    int id,
  ) async {
    final cacheKey = 'quiz_detail_$id';
    try {
      final data = await ApiService.fetchQuizDetail(id);
      await LocalCache.save(cacheKey, data);
      return CachedResult(data: data, fromCache: false);
    } catch (e) {
      final cached = await LocalCache.load(cacheKey);
      if (cached != null) {
        return CachedResult(
          data: cached as Map<String, dynamic>,
          fromCache: true,
        );
      }
      rethrow;
    }
  }
}
