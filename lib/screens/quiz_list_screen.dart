import 'package:flutter/material.dart';
import '../services/repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/app_states.dart';
import '../widgets/offline_banner.dart';
import '../widgets/responsive_content.dart';
import '../widgets/ui_kit.dart';
import 'quiz_play_screen.dart';

/// Liste des quiz. Sans paramètre : onglet « Quiz » (tous les quiz).
/// Avec matiereId/serieId/classeId : quiz de cette combinaison.
class QuizListScreen extends StatefulWidget {
  final int? matiereId;
  final String? matiereNom;
  final int? serieId;
  final String? serieCode;
  final int? classeId;
  final String? classeNom;

  const QuizListScreen({
    super.key,
    this.matiereId,
    this.matiereNom,
    this.serieId,
    this.serieCode,
    this.classeId,
    this.classeNom,
  });

  bool get estFiltre => matiereId != null;

  @override
  State<QuizListScreen> createState() => _QuizListScreenState();
}

class _QuizListScreenState extends State<QuizListScreen> {
  late Future<CachedResult<List<dynamic>>> _quizFuture;

  @override
  void initState() {
    super.initState();
    _quizFuture = _charger();
  }

  Future<CachedResult<List<dynamic>>> _charger() => Repository.getQuizzes(
        matiereId: widget.matiereId,
        serieId: widget.serieId,
        classeId: widget.classeId,
      );

  Future<void> _refresh() async {
    final f = _charger();
    setState(() => _quizFuture = f);
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.estFiltre
        ? AppBarTitle(
            widget.matiereNom ?? "Quiz",
            subtitle: "${widget.classeNom ?? ''} · Série ${widget.serieCode ?? ''}",
          )
        : const AppBarTitle("Quiz", subtitle: "Tous les quiz disponibles");

    return Scaffold(
      appBar: AppBar(title: title),
      drawer: widget.estFiltre ? null : const AppDrawer(),
      body: FutureBuilder<CachedResult<List<dynamic>>>(
        future: _quizFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState();
          }
          if (snapshot.hasError) {
            return ErrorState(error: snapshot.error.toString(), onRetry: _refresh);
          }
          final result = snapshot.data!;
          final quizzes = result.data;
          if (quizzes.isEmpty) {
            return EmptyState(
              icon: Icons.quiz_outlined,
              title: "Aucun quiz pour le moment",
              message: "Les quiz sont générés à partir des anciens sujets et ajoutés au fur et à mesure.",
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
                      itemCount: quizzes.length,
                      itemBuilder: (context, index) {
                        final quiz = quizzes[index];
                        final matiere = quiz["matiere"]?["nom"] ?? "";
                        final serie = quiz["serie"]?["code"] ?? "";
                        final classe = quiz["classe"]?["nom"] ?? "";
                        final nb = (quiz["nombre_questions"] ?? 0) as int;
                        return ListCard(
                          icon: Icons.quiz_outlined,
                          title: quiz["titre"] ?? "",
                          subtitle: "$matiere · $classe $serie".trim(),
                          pills: [Pill(pluriel(nb, "question"), icon: Icons.help_outline)],
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => QuizPlayScreen(
                                  quizId: quiz["id"],
                                  quizTitre: quiz["titre"] ?? "",
                                ),
                              ),
                            );
                          },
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
