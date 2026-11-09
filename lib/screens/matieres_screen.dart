import 'package:flutter/material.dart';
import '../services/repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_states.dart';
import '../widgets/offline_banner.dart';
import '../widgets/responsive_content.dart';
import '../widgets/ui_kit.dart';
import 'quiz_play_screen.dart';
import 'sujets_list_screen.dart';

/// Après le choix de la série : matières du programme avec leur
/// coefficient, et deux actions nommées par matière — s'entraîner
/// (quiz) ou consulter les anciens sujets.
class MatieresScreen extends StatefulWidget {
  final int classeId;
  final String classeNom;
  final int serieId;
  final String serieCode;

  const MatieresScreen({
    super.key,
    required this.classeId,
    required this.classeNom,
    required this.serieId,
    required this.serieCode,
  });

  @override
  State<MatieresScreen> createState() => _MatieresScreenState();
}

class _MatieresScreenState extends State<MatieresScreen> {
  late Future<CachedResult<List<dynamic>>> _programmeFuture;

  @override
  void initState() {
    super.initState();
    _programmeFuture = _charger();
  }

  Future<CachedResult<List<dynamic>>> _charger() =>
      Repository.getProgramme(serieId: widget.serieId, classeId: widget.classeId);

  Future<void> _refresh() async {
    final f = _charger();
    setState(() => _programmeFuture = f);
    try {
      await f;
    } catch (_) {}
  }

  void _ouvrirQuiz(Map<String, dynamic> matiere) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuizPlayScreen(
          classeId: widget.classeId,
          serieId: widget.serieId,
          matiereId: matiere["id"],
          quizTitre: matiere["nom"] ?? "Quiz",
        ),
      ),
    );
  }

  void _ouvrirSujets(Map<String, dynamic> matiere) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SujetsListScreen(
          matiereId: matiere["id"],
          matiereNom: matiere["nom"],
          serieId: widget.serieId,
          classeId: widget.classeId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppBarTitle(
          "Matières",
          subtitle: "${widget.classeNom} · Série ${widget.serieCode}",
        ),
      ),
      body: FutureBuilder<CachedResult<List<dynamic>>>(
        future: _programmeFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState();
          }
          if (snapshot.hasError) {
            return ErrorState(error: snapshot.error.toString(), onRetry: _refresh);
          }
          final result = snapshot.data!;
          final programme = result.data;
          if (programme.isEmpty) {
            return EmptyState(
              title: "Aucune matière",
              message: "Le programme de cette classe et de cette série n'est pas encore disponible.",
              onRetry: _refresh,
            );
          }
          return Column(
            children: [
              if (result.fromCache) const OfflineBanner(),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: ResponsiveContent(
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(vertical: Space.md),
                      itemCount: programme.length,
                      itemBuilder: (context, index) {
                        final ligne = programme[index];
                        final matiere = ligne["matiere"] as Map<String, dynamic>;
                        return _MatiereCard(
                          nom: matiere["nom"] ?? "",
                          coefficient: formaterCoefficient(ligne["coefficient"]),
                          onQuiz: () => _ouvrirQuiz(matiere),
                          onSujets: () => _ouvrirSujets(matiere),
                        );
                      },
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

class _MatiereCard extends StatelessWidget {
  final String nom;
  final String coefficient;
  final VoidCallback onQuiz;
  final VoidCallback onSujets;

  const _MatiereCard({
    required this.nom,
    required this.coefficient,
    required this.onQuiz,
    required this.onSujets,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(Icons.menu_book_outlined, color: scheme.onPrimaryContainer, size: 20),
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Text(nom, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                ),
                const SizedBox(width: Space.sm),
                Pill("Coef. $coefficient"),
              ],
            ),
            const SizedBox(height: Space.md),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onQuiz,
                    icon: const Icon(Icons.quiz_outlined, size: 18),
                    label: const Text("S'entraîner"),
                  ),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onSujets,
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text("Anciens sujets"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
