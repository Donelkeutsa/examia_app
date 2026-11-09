/// Traduit une exception technique (timeout Dart, pas de réseau,
/// message brut renvoyé par le backend) en message court et
/// compréhensible pour l'élève — évite d'afficher des stack traces
/// ou des blocs JSON bruts à l'écran.
String messageErreurLisible(Object erreur) {
  final texte = erreur.toString();

  if (texte.contains("TimeoutException")) {
    return "Le serveur met trop de temps à répondre. Vérifie ta "
        "connexion et réessaie.";
  }
  if (texte.contains("SocketException") ||
      texte.contains("Failed host lookup") ||
      texte.contains("Connection refused") ||
      texte.contains("Network is unreachable")) {
    return "Impossible de contacter le serveur. Vérifie ta connexion "
        "internet.";
  }
  if (texte.contains("HandshakeException") || texte.contains("CERTIFICATE")) {
    return "Connexion sécurisée impossible avec le serveur.";
  }

  // Message déjà propre venant de notre propre backend (Django
  // renvoie des messages courts en français) — on retire juste le
  // préfixe technique "Exception: " ajouté par Dart.
  if (texte.startsWith("Exception: ")) {
    final message = texte.replaceFirst("Exception: ", "");
    // Filet de sécurité : si malgré tout un message brut/long passe
    // au travers (ex : erreur inattendue non couverte ci-dessus), on
    // évite d'afficher un pavé illisible.
    if (message.length > 150) {
      return "Une erreur inattendue est survenue. Réessaie plus tard.";
    }
    return message;
  }

  return "Une erreur inattendue est survenue. Réessaie plus tard.";
}