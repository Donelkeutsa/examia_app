# ExamIA — Application mobile

**ExamIA** aide les élèves du secondaire à préparer le **Probatoire** et le **Bac** : anciens sujets, quiz et un assistant IA qui explique les réponses et corrige les copies.
Ce dépôt contient l'**application mobile Flutter**. L'API Django se trouve ici → [ExamIA (backend)](https://github.com/Donelkeutsa/ExamIA).

<p align="center">
  <img src="docs/captures/accueil.png" alt="Accueil : choix de la classe" width="250">
  <img src="docs/captures/sujets.png" alt="Anciens sujets" width="250">
  <img src="docs/captures/correction.png" alt="Correction d'un sujet par l'IA" width="250">
</p>

## Fonctionnalités

- **Réviser** : navigation par classe (Première, Terminale) puis par série et matière
- **Anciens sujets** : lecture des sujets PDF directement dans l'application
- **Quiz** : quiz par matière avec score
- **Assistant IA** : chat pour poser ses questions, explication d'une réponse au quiz
- **Corrections** : l'élève envoie sa réponse (texte ou photo) et reçoit une correction de l'IA, avec historique
- **Mode hors-ligne** : les données déjà consultées restent disponibles sans réseau (cache SQLite)
- **Compte élève** : connexion sécurisée, token stocké dans le stockage sécurisé du téléphone
- Compteur des **demandes IA restantes** pour la journée

## Technologies

| Rôle | Packages |
|---|---|
| Interface | Flutter, Material 3 |
| Appels à l'API | `http` |
| Cache hors-ligne | `sqflite`, `path_provider` |
| Sécurité | `flutter_secure_storage` |
| Lecture des sujets | `flutter_pdfview` |
| Photos des copies | `image_picker` |
| Affichage des réponses IA | `flutter_markdown_plus` |

## Structure du projet

```
lib/
├── main.dart          # Démarrage, vérification de connexion, barre de navigation
├── screens/           # Écrans : classes, séries, sujets, quiz, chat IA, corrections…
├── Services/
│   ├── api_service.dart     # Tous les appels à l'API Django
│   ├── auth_service.dart    # Connexion / déconnexion
│   ├── token_storage.dart   # Token dans le stockage sécurisé
│   └── local_cache.dart     # Cache SQLite pour le mode hors-ligne
├── widgets/           # Composants réutilisables (chat, correction, états vides…)
└── theme/             # Couleurs et styles
```

## Lancer le projet

**Prérequis** : Flutter installé, un téléphone Android (ou émulateur), et le [backend ExamIA](https://github.com/Donelkeutsa/ExamIA) lancé sur le port 55000.

```bash
git clone https://github.com/Donelkeutsa/examia_app.git
cd examia_app
flutter pub get
```

L'adresse de l'API se règle dans `lib/Services/api_service.dart` (variable `baseUrl`).
Avec un téléphone branché en USB, le plus simple est :

```bash
adb reverse tcp:55000 tcp:55000     # le téléphone accède au backend du PC
flutter run
```

et `baseUrl = "http://127.0.0.1:55000/api"`.

## Vidéo démo

## Auteur

**FOLEFACK KEUTSA DONEL** — Ingénieur en génie logiciel · [GitHub](https://github.com/Donelkeutsa)
