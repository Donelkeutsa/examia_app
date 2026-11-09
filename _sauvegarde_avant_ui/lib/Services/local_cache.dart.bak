import 'dart:convert';
import 'package:sqflite/sqflite.dart';

/// Cache local clé-valeur basé sur SQLite : à chaque appel API réussi,
/// on sauvegarde la réponse en JSON sous une clé (ex: "classes",
/// "quiz_detail_5"). Si le réseau est indisponible, on relit la
/// dernière version connue au lieu d'échouer complètement.
///
/// Choix volontaire pour la V1 : un simple cache clé-valeur plutôt
/// qu'une vraie base relationnelle locale dupliquant les tables
/// Django. Plus simple à maintenir en solo, largement suffisant pour
/// "revoir ce qu'on a déjà téléchargé sans réseau". Une base
/// relationnelle locale pourra être introduite plus tard si un besoin
/// de requêtes hors-ligne complexes apparaît (filtres croisés, etc).
class LocalCache {
  static Database? _database;

  static Future<Database> _getDatabase() async {
    if (_database != null) return _database!;

    final dbPath = await getDatabasesPath();
    _database = await openDatabase(
      '$dbPath/examia_cache.db',
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cache_entries (
            cache_key TEXT PRIMARY KEY,
            json_data TEXT NOT NULL,
            cached_at TEXT NOT NULL
          )
        ''');
      },
    );
    return _database!;
  }

  /// Sauvegarde une donnée (List ou Map, tout ce qui est JSON-encodable)
  /// sous la clé donnée, en écrasant la valeur précédente s'il y en a une.
  static Future<void> save(String key, dynamic data) async {
    final db = await _getDatabase();
    await db.insert(
      'cache_entries',
      {
        'cache_key': key,
        'json_data': jsonEncode(data),
        'cached_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Relit une donnée mise en cache. Retourne null si la clé n'existe
  /// pas encore (ex: premier lancement de l'app, jamais eu de réseau).
  static Future<dynamic> load(String key) async {
    final db = await _getDatabase();
    final rows = await db.query(
      'cache_entries',
      where: 'cache_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['json_data'] as String);
  }

  /// Vide entièrement le cache — utile pour un bouton "Vider le cache"
  /// dans les paramètres, ou pour déboguer.
  static Future<void> clear() async {
    final db = await _getDatabase();
    await db.delete('cache_entries');
  }
}