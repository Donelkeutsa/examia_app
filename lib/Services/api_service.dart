import 'dart:convert';
import 'package:http/http.dart' as http;
import 'token_storage.dart';

/// ⚠️ REMPLACE cette adresse par TON adresse IPv4 locale (trouvée avec
/// `ipconfig` sur ton PC), pas 127.0.0.1 — le téléphone ne peut pas
/// atteindre "localhost" du PC, il a besoin de l'adresse réseau réelle.
/// Exemple : "192.168.1.42"
const String baseUrl = "http://192.168.19.51:55000/api";

/// Appels réseau purs, sans logique de cache — la gestion du mode hors
/// ligne (repli automatique sur le cache local) vit dans Repository,
/// pas ici. Cette séparation permet de tester/débugger les deux
/// aspects indépendamment.
class ApiService {
  /// En-têtes d'authentification pour les endpoints personnels
  /// (corrections, chat, quiz, résultats) — lit le jeton depuis le
  /// coffre-fort natif du téléphone (TokenStorage), pas le cache
  /// SQLite classique.
  static Future<Map<String, String>> _authHeaders() async {
    final token = await TokenStorage.getToken();
    if (token is String && token.isNotEmpty) {
      return {"Authorization": "Token $token"};
    }
    return {};
  }

  static Future<List<dynamic>> _getList(String path) async {
    final response = await http
        .get(Uri.parse("$baseUrl$path"))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data["results"] as List<dynamic>;
    } else {
      throw Exception(
        "Erreur API (${response.statusCode}) : ${response.body}",
      );
    }
  }

  /// Récupère la liste des Classes (Première/Terminale).
  static Future<List<dynamic>> fetchClasses() => _getList("/classes/");

  /// Récupère les Séries (A4, C, D, TI).
  static Future<List<dynamic>> fetchSeries() => _getList("/series/");

  /// Récupère les Quiz disponibles (liste légère, sans questions).
  /// Filtres optionnels par id : matiere, serie, classe.
  static Future<List<dynamic>> fetchQuizzes({
    int? matiereId,
    int? serieId,
    int? classeId,
  }) async {
    final params = <String, String>{};
    if (matiereId != null) params["matiere"] = matiereId.toString();
    if (serieId != null) params["serie"] = serieId.toString();
    if (classeId != null) params["classe"] = classeId.toString();

    final uri = Uri.parse(
      "$baseUrl/quiz/",
    ).replace(queryParameters: params.isEmpty ? null : params);

    final response = await http.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data["results"] as List<dynamic>;
    } else {
      throw Exception(
        "Erreur API (${response.statusCode}) : ${response.body}",
      );
    }
  }

  /// Récupère le "programme" (matières + coefficients) d'une Série
  /// pour une Classe donnée — c'est cet endpoint qui permet de savoir
  /// quelles matières proposer à l'élève une fois sa Série choisie.
  static Future<List<dynamic>> fetchProgramme({
    required int serieId,
    required int classeId,
  }) async {
    final uri = Uri.parse("$baseUrl/programme/").replace(
      queryParameters: {
        "serie": serieId.toString(),
        "classe": classeId.toString(),
      },
    );

    final response = await http.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data["results"] as List<dynamic>;
    } else {
      throw Exception(
        "Erreur API (${response.statusCode}) : ${response.body}",
      );
    }
  }

  /// Récupère le détail complet d'un quiz (questions + options
  /// imbriquées). Contrairement aux listes, cet endpoint n'est PAS
  /// paginé par DRF (c'est un objet unique, pas une collection).
  static Future<Map<String, dynamic>> fetchQuizDetail(int id) async {
    final response = await http
        .get(Uri.parse("$baseUrl/quiz/$id/"))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(
        "Erreur API (${response.statusCode}) : ${response.body}",
      );
    }
  }

  /// Demande à l'IA d'expliquer une question (endpoint /questions/<id>/expliquer/).
  /// L'IA n'est réellement appelée que la toute première fois pour
  /// cette question — les demandes suivantes relisent un cache côté
  /// serveur, ce qui se reflète dans "depuis_cache" dans la réponse.
  /// Public (pas besoin de compte) : pas de données personnelles ici.
  static Future<Map<String, dynamic>> explainQuestion({
    required int questionId,
    int? optionChoisieId,
  }) async {
    final uri = Uri.parse("$baseUrl/questions/$questionId/expliquer/");
    final response = await http
        .post(
          uri,
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({
            if (optionChoisieId != null) "option_choisie_id": optionChoisieId,
          }),
        )
        .timeout(const Duration(seconds: 20));
    // Timeout plus long que les autres appels : la toute première
    // génération par l'IA peut prendre plusieurs secondes.

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) {
      return data;
    } else {
      throw Exception(data["erreur"] ?? "Erreur inconnue (${response.statusCode})");
    }
  }

  /// Consulte le quota IA quotidien du compte connecté, sans le
  /// consommer. Utile pour afficher "X demandes restantes" dans
  /// l'interface avant que l'élève ne lance une correction/question.
  static Future<Map<String, dynamic>> fetchQuota() async {
    final uri = Uri.parse("$baseUrl/quota/");
    final response = await http
        .get(uri, headers: await _authHeaders())
        .timeout(const Duration(seconds: 8));
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) {
      return data;
    } else {
      throw Exception(data["erreur"] ?? "Erreur inconnue (${response.statusCode})");
    }
  }

  /// Soumet une réponse d'élève pour correction par l'IA — texte
  /// et/ou photo de copie manuscrite (au moins l'un des deux).
  /// [imagePath] est le chemin local du fichier image (venant
  /// d'image_picker), pas les octets bruts. Nécessite un compte.
  static Future<Map<String, dynamic>> submitCorrection({
    int? sujetId,
    String? texteReponse,
    String? imagePath,
  }) async {
    final uri = Uri.parse("$baseUrl/corrections/");
    final request = http.MultipartRequest("POST", uri);
    request.headers.addAll(await _authHeaders());
    if (sujetId != null) request.fields["sujet"] = sujetId.toString();
    if (texteReponse != null && texteReponse.isNotEmpty) {
      request.fields["texte_reponse"] = texteReponse;
    }
    if (imagePath != null) {
      request.files.add(await http.MultipartFile.fromPath("image", imagePath));
    }

    // Timeout généreux : upload d'image + génération IA peuvent
    // prendre du temps sur une connexion lente.
    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 40),
    );
    final response = await http.Response.fromStream(streamedResponse);
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) {
      return data;
    } else {
      throw Exception(data["erreur"] ?? "Erreur inconnue (${response.statusCode})");
    }
  }

  /// Envoie un message dans le chat IA (libre ou lié à un sujet/question)
  /// et renvoie la réponse générée. Nécessite un compte.
  static Future<Map<String, dynamic>> sendChatMessage({
    required String message,
    int? sujetId,
    int? questionId,
  }) async {
    final uri = Uri.parse("$baseUrl/chat/");
    final headers = {"Content-Type": "application/json"};
    headers.addAll(await _authHeaders());
    final response = await http
        .post(
          uri,
          headers: headers,
          body: jsonEncode({
            "message": message,
            if (sujetId != null) "sujet": sujetId,
            if (questionId != null) "question": questionId,
          }),
        )
        .timeout(const Duration(seconds: 20));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) {
      return data;
    } else {
      throw Exception(data["erreur"] ?? "Erreur inconnue (${response.statusCode})");
    }
  }

  /// Récupère l'historique d'un fil de discussion (libre, ou lié à un
  /// sujet/question précis selon ce qui est fourni). Nécessite un compte.
  static Future<List<dynamic>> fetchChatHistory({
    int? sujetId,
    int? questionId,
  }) async {
    final params = <String, String>{};
    if (sujetId != null) params["sujet"] = sujetId.toString();
    if (questionId != null) params["question"] = questionId.toString();

    final uri = Uri.parse(
      "$baseUrl/chat/",
    ).replace(queryParameters: params.isEmpty ? null : params);
    final response = await http
        .get(uri, headers: await _authHeaders())
        // Délai généreux : la toute première ouverture d'une
        // conversation liée à un sujet déclenche l'extraction
        // complète du PDF par l'IA (peut prendre 20-30s sur un
        // document long) — les ouvertures suivantes relisent le
        // cache et répondent en une fraction de seconde.
        .timeout(const Duration(seconds: 40));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(data["erreur"] ?? "Erreur inconnue (${response.statusCode})");
    }
  }

  /// Liste les anciens sujets (PDF) pour une combinaison précise
  /// classe/série/matière, triés par année/session côté serveur.
  /// Public (pas besoin de compte).
  static Future<List<dynamic>> fetchSujets({
    required int classeId,
    required int serieId,
    required int matiereId,
  }) async {
    final uri = Uri.parse("$baseUrl/sujets/").replace(
      queryParameters: {
        "classe": classeId.toString(),
        "serie": serieId.toString(),
        "matiere": matiereId.toString(),
      },
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      // Le endpoint est paginé (DRF PageNumberPagination) : les résultats
      // sont dans "results", pas directement à la racine.
      return data["results"] as List<dynamic>? ?? [];
    } else {
      throw Exception("Erreur inconnue (${response.statusCode})");
    }
  }

  /// Récupère le détail d'UN sujet précis (dont l'URL du PDF) — utilisé
  /// pour afficher un bouton "Voir le sujet" dans une conversation liée
  /// à ce sujet, quel que soit le point d'entrée (liste des sujets,
  /// historique des conversations...). Public (pas besoin de compte).
  static Future<Map<String, dynamic>> fetchSujetDetail(int sujetId) async {
    final uri = Uri.parse("$baseUrl/sujets/$sujetId/");
    final response = await http.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception("Erreur inconnue (${response.statusCode})");
    }
  }

  /// Liste les fils de discussion distincts du compte connecté (pour
  /// le tiroir latéral de l'écran IA — historique des conversations).
  static Future<List<dynamic>> fetchConversations() async {
    final uri = Uri.parse("$baseUrl/chat/conversations/");
    final response = await http
        .get(uri, headers: await _authHeaders())
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(data["erreur"] ?? "Erreur inconnue (${response.statusCode})");
    }
  }

  /// Liste les corrections déjà obtenues par le compte connecté —
  /// utilisé par l'écran dédié "Correction" (sujet + corrigé, sans le
  /// bruit d'une conversation).
  static Future<List<dynamic>> fetchCorrections() async {
    final uri = Uri.parse("$baseUrl/corrections/");
    final response = await http
        .get(uri, headers: await _authHeaders())
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(data["erreur"] ?? "Erreur inconnue (${response.statusCode})");
    }
  }

  /// Récupère TOUTES les questions disponibles pour une combinaison
  /// classe/série/matière, mélangées et indépendantes de l'année
  /// d'origine du sujet (voir QuizPoolView côté Django). Remplace la
  /// logique "un quiz = un ancien sujet précis" par une session de
  /// révision unique par matière. Public (pas besoin de compte).
  static Future<Map<String, dynamic>> fetchQuizPool({
    required int classeId,
    required int serieId,
    required int matiereId,
  }) async {
    final uri = Uri.parse("$baseUrl/quiz/pool/").replace(
      queryParameters: {
        "classe": classeId.toString(),
        "serie": serieId.toString(),
        "matiere": matiereId.toString(),
      },
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(data["erreur"] ?? "Erreur inconnue (${response.statusCode})");
    }
  }

  /// Soumet les réponses d'une session de quiz (mode quiz précis OU
  /// mode "lot mélangé" par matière) et récupère le score + la
  /// correction détaillée par question (bonne réponse enfin révélée).
  /// Nécessite un compte (les résultats sont personnels).
  static Future<Map<String, dynamic>> submitResultats({
    int? quizId,
    int? classeId,
    int? serieId,
    int? matiereId,
    required List<Map<String, dynamic>> reponses,
  }) async {
    final uri = Uri.parse("$baseUrl/resultats/");
    final headers = {"Content-Type": "application/json"};
    headers.addAll(await _authHeaders());
    final response = await http
        .post(
          uri,
          headers: headers,
          body: jsonEncode({
            if (quizId != null) "quiz_id": quizId,
            if (classeId != null) "classe_id": classeId,
            if (serieId != null) "serie_id": serieId,
            if (matiereId != null) "matiere_id": matiereId,
            "reponses": reponses,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) {
      return data;
    } else {
      throw Exception(data["erreur"] ?? "Erreur inconnue (${response.statusCode})");
    }
  }
}