import 'package:flutter/material.dart';
import 'screens/connexion_screen.dart';
import 'screens/corrections_history_screen.dart';
import 'screens/ia_hub_screen.dart';
import 'screens/quiz_list_screen.dart';
import 'screens/series_screen.dart';
import 'services/auth_service.dart';
import 'services/repository.dart';
import 'theme/app_theme.dart';
import 'widgets/app_drawer.dart';
import 'widgets/app_logo.dart';
import 'widgets/app_states.dart';
import 'widgets/offline_banner.dart';
import 'widgets/responsive_content.dart';
import 'widgets/ui_kit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await chargerThemeMode();
  runApp(const ExamIAApp());
}

class ExamIAApp extends StatelessWidget {
  const ExamIAApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'ExamIA',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: const AuthGate(),
        );
      },
    );
  }
}

/// Au démarrage : jeton enregistré → application, sinon connexion.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: AuthService.estConnecte(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: AppLogo(height: 48)));
        }
        return (snapshot.data ?? false) ? const RootShell() : const ConnexionScreen();
      },
    );
  }
}

/// Coquille principale : 4 onglets. IndexedStack garde l'état de chaque
/// onglet quand on passe de l'un à l'autre.
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _currentIndex = 0;

  static const _screens = [
    ClassesScreen(),
    QuizListScreen(),
    IaHubScreen(),
    CorrectionsHistoryScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Réviser',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            selectedIcon: Icon(Icons.quiz),
            label: 'Quiz',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Assistant',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Corrections',
          ),
        ],
      ),
    );
  }
}

/// Onglet « Réviser » : bandeau d'accueil puis liste des classes.
/// Point d'entrée du parcours : Classe → Série → Matière.
class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  late Future<CachedResult<List<dynamic>>> _classesFuture;

  @override
  void initState() {
    super.initState();
    _classesFuture = Repository.getClasses();
  }

  Future<void> _refresh() async {
    final f = Repository.getClasses();
    setState(() => _classesFuture = f);
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const AppLogo()),
      drawer: const AppDrawer(),
      body: FutureBuilder<CachedResult<List<dynamic>>>(
        future: _classesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState();
          }
          if (snapshot.hasError) {
            return ErrorState(error: snapshot.error.toString(), onRetry: _refresh);
          }
          final result = snapshot.data!;
          final classes = result.data;

          return Column(
            children: [
              if (result.fromCache) const OfflineBanner(),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: ResponsiveContent(
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: Space.xl),
                      children: [
                        Container(
                          margin: const EdgeInsets.fromLTRB(Space.page, Space.sm, Space.page, 0),
                          padding: const EdgeInsets.all(Space.lg),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(Radii.lg),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.auto_stories_outlined, size: 32, color: scheme.onPrimaryContainer),
                              const SizedBox(width: Space.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Prêt à réviser ?",
                                      style: text.titleMedium?.copyWith(color: scheme.onPrimaryContainer),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      "Anciens sujets, quiz et assistant IA pour le Probatoire et le Bac.",
                                      style: text.bodyMedium?.copyWith(color: scheme.onPrimaryContainer),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SectionHeader("Choisis ta classe"),
                        if (classes.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: Space.xl),
                            child: EmptyState(
                              title: "Aucune classe pour le moment",
                              message: "Le contenu n'est pas encore disponible. Tire vers le bas pour actualiser.",
                            ),
                          )
                        else
                          ...classes.map(
                            (classe) => ListCard(
                              icon: Icons.school_outlined,
                              title: classe["nom"] ?? "",
                              subtitle: "Voir les séries",
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => SeriesScreen(
                                      classeNom: classe["nom"],
                                      classeId: classe["id"],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
