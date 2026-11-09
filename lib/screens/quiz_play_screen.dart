import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import '../services/api_service.dart';
import '../services/repository.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_pressable.dart';
import '../widgets/app_states.dart';
import '../widgets/offline_banner.dart';
import '../widgets/responsive_content.dart';
import '../widgets/ui_kit.dart';
import 'ia_chat_screen.dart';

/// Écran « Utiliser un quiz » : une question à la fois, puis la note
/// sur 20 et la correction détaillée calculées par le serveur.
///
/// Deux modes :
/// - [quizId] : un quiz précis (passe par le cache hors ligne) ;
/// - [classeId]+[serieId]+[matiereId] : lot mélangé de toutes les
///   questions de cette matière (mode utilisé depuis « Matières »).
///
/// L'API ne renvoie jamais la bonne réponse avant la soumission.
class QuizPlayScreen extends StatefulWidget {
  final int? quizId;
  final int? classeId;
  final int? serieId;
  final int? matiereId;
  final String quizTitre;

  const QuizPlayScreen({
    super.key,
    this.quizId,
    this.classeId,
    this.serieId,
    this.matiereId,
    required this.quizTitre,
  }) : assert(
         quizId != null ||
             (classeId != null && serieId != null && matiereId != null),
         "Fournis soit quizId, soit classeId+serieId+matiereId.",
       );

  @override
  State<QuizPlayScreen> createState() => _QuizPlayScreenState();
}

class _QuizPlayScreenState extends State<QuizPlayScreen> {
  late Future<CachedResult<Map<String, dynamic>>> _quizFuture;
  int _currentIndex = 0;
  final Map<int, int> _selectedOptionByQuestion = {};
  bool _finished = false;
  bool _soumissionEnCours = false;
  Map<String, dynamic>? _resultatSoumis;
  String? _erreurSoumission;
  List<dynamic> _questionsCache = [];

  @override
  void initState() {
    super.initState();
    _quizFuture = _charger();
  }

  Future<CachedResult<Map<String, dynamic>>> _charger() {
    if (widget.quizId != null) {
      return Repository.getQuizDetail(widget.quizId!);
    }
    return _chargerPool();
  }

  Future<CachedResult<Map<String, dynamic>>> _chargerPool() async {
    final data = await ApiService.fetchQuizPool(
      classeId: widget.classeId!,
      serieId: widget.serieId!,
      matiereId: widget.matiereId!,
    );
    return CachedResult(data: data, fromCache: false);
  }

  void _refresh() {
    setState(() {
      _quizFuture = _charger();
      _currentIndex = 0;
      _selectedOptionByQuestion.clear();
      _finished = false;
      _soumissionEnCours = false;
      _resultatSoumis = null;
      _erreurSoumission = null;
    });
  }

  /// Un quiz est « en cours » dès qu'une réponse a été donnée et tant
  /// que la note n'est pas affichée : quitter ferait perdre les réponses.
  bool get _enCours => _selectedOptionByQuestion.isNotEmpty && !_finished;

  Future<bool> _confirmerSortie() async {
    final quitter = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Quitter le quiz ?"),
        content: const Text("Tes réponses ne seront pas enregistrées."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Continuer le quiz")),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Quitter")),
        ],
      ),
    );
    return quitter == true;
  }

  void _selectOption(int questionId, int optionId) {
    setState(() => _selectedOptionByQuestion[questionId] = optionId);
  }

  void _goNext(int totalQuestions) {
    if (_currentIndex < totalQuestions - 1) {
      setState(() => _currentIndex++);
    } else {
      setState(() => _finished = true);
      _soumettreResultats();
    }
  }

  void _goPrevious() {
    if (_currentIndex > 0) setState(() => _currentIndex--);
  }

  Future<void> _soumettreResultats() async {
    setState(() {
      _soumissionEnCours = true;
      _erreurSoumission = null;
    });
    try {
      final reponses = _questionsCache.map((q) {
        final questionId = (q as Map<String, dynamic>)["id"] as int;
        return {"question_id": questionId, "option_id": _selectedOptionByQuestion[questionId]};
      }).toList();

      final result = await ApiService.submitResultats(
        quizId: widget.quizId,
        classeId: widget.classeId,
        serieId: widget.serieId,
        matiereId: widget.matiereId,
        reponses: reponses,
      );
      if (mounted) setState(() => _resultatSoumis = result);
    } catch (e) {
      if (mounted) setState(() => _erreurSoumission = e.toString());
    } finally {
      if (mounted) setState(() => _soumissionEnCours = false);
    }
  }

  void _showExplanation(int questionId, int? selectedOptionId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ExplanationSheet(questionId: questionId, optionChoisieId: selectedOptionId),
    );
  }

  void _poserQuestion(int questionId, String? enonce) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => IaChatScreen(questionId: questionId, contextLabel: enonce?.trim(), titre: "Poser une question"),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_enCours,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmerSortie()) nav.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: AppBarTitle(
            widget.quizTitre,
            subtitle: widget.quizId == null ? "Entraînement — questions mélangées" : "Quiz",
          ),
        ),
        body: FutureBuilder<CachedResult<Map<String, dynamic>>>(
          future: _quizFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingState(message: "Préparation des questions…");
            }
            if (snapshot.hasError) {
              return ErrorState(error: snapshot.error.toString(), onRetry: _refresh);
            }

            final result = snapshot.data!;
            final questions = (result.data["questions"] as List<dynamic>? ?? []);
            _questionsCache = questions;

            if (questions.isEmpty) {
              return EmptyState(
                icon: Icons.quiz_outlined,
                title: "Pas encore de questions",
                message: "Aucune question n'est disponible pour cette matière pour le moment. Reviens bientôt !",
                onRetry: _refresh,
              );
            }

            return Column(
              children: [
                if (result.fromCache) const OfflineBanner(),
                Expanded(
                  child: _finished
                      ? _QuizFinishedView(
                          questions: questions,
                          soumissionEnCours: _soumissionEnCours,
                          resultat: _resultatSoumis,
                          erreur: _erreurSoumission,
                          onRetrySoumission: _soumettreResultats,
                          onRestart: _refresh,
                          onClose: () => Navigator.of(context).pop(),
                        )
                      : _buildQuestion(context, questions),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildQuestion(BuildContext context, List<dynamic> questions) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final question = questions[_currentIndex] as Map<String, dynamic>;
    final options = (question["options"] as List<dynamic>? ?? []);
    final questionId = question["id"] as int;
    final selectedOptionId = _selectedOptionByQuestion[questionId];
    final isLast = _currentIndex == questions.length - 1;
    final repondu = selectedOptionId != null;

    return ResponsiveContent(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.md, Space.page, 0),
            child: Row(
              children: [
                Text("Question ${_currentIndex + 1} sur ${questions.length}", style: text.labelLarge),
                const Spacer(),
                Text(
                  pluriel(_selectedOptionByQuestion.length, "réponse"),
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, Space.sm, Space.page, 0),
            child: LinearProgressIndicator(
              value: (_currentIndex + 1) / questions.length,
              minHeight: 6,
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero).animate(animation),
                  child: child,
                ),
              ),
              child: ListView(
                key: ValueKey(questionId),
                padding: const EdgeInsets.fromLTRB(Space.page, Space.lg, Space.page, Space.lg),
                children: [
                  Text(question["enonce"] ?? "", style: text.titleMedium?.copyWith(height: 1.35)),
                  const SizedBox(height: Space.lg),
                  ...options.map((option) {
                    final optionMap = option as Map<String, dynamic>;
                    final optionId = optionMap["id"] as int;
                    return _OptionTile(
                      texte: optionMap["texte"] ?? "",
                      selected: optionId == selectedOptionId,
                      onTap: () => _selectOption(questionId, optionId),
                    );
                  }),
                  const SizedBox(height: Space.sm),
                  Wrap(
                    spacing: Space.sm,
                    runSpacing: Space.xs,
                    children: [
                      ActionChip(
                        avatar: Icon(Icons.lightbulb_outline, size: 18, color: scheme.primary),
                        label: const Text("Pourquoi ?"),
                        tooltip: repondu ? "Voir l'explication" : "Réponds d'abord à la question",
                        onPressed: repondu ? () => _showExplanation(questionId, selectedOptionId) : null,
                      ),
                      ActionChip(
                        avatar: Icon(Icons.chat_bubble_outline, size: 18, color: scheme.primary),
                        label: const Text("Poser une question"),
                        onPressed: () => _poserQuestion(questionId, question["enonce"] as String?),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.page, Space.sm, Space.page, Space.md),
              child: Row(
                children: [
                  if (_currentIndex > 0) ...[
                    Expanded(
                      child: OutlinedButton(onPressed: _goPrevious, child: const Text("Précédent")),
                    ),
                    const SizedBox(width: Space.md),
                  ],
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: repondu ? () => _goNext(questions.length) : null,
                      child: Text(isLast ? "Voir ma note" : "Suivant"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String texte;
  final bool selected;
  final VoidCallback onTap;

  const _OptionTile({required this.texte, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: Semantics(
        selected: selected,
        button: true,
        child: AnimatedPressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: 14),
            decoration: BoxDecoration(
              color: selected ? scheme.primaryContainer : scheme.surface,
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: selected ? scheme.primary : scheme.outline, width: selected ? 2 : 1),
            ),
            child: Row(
              children: [
                Icon(
                  selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: Space.md),
                Expanded(child: Text(texte, style: Theme.of(context).textTheme.bodyLarge)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Explication IA d'une question (chargement / résultat / réessai).
class _ExplanationSheet extends StatefulWidget {
  final int questionId;
  final int? optionChoisieId;

  const _ExplanationSheet({required this.questionId, required this.optionChoisieId});

  @override
  State<_ExplanationSheet> createState() => _ExplanationSheetState();
}

class _ExplanationSheetState extends State<_ExplanationSheet> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<Map<String, dynamic>> _fetch() =>
      ApiService.explainQuestion(questionId: widget.questionId, optionChoisieId: widget.optionChoisieId);

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Space.xl,
          0,
          Space.xl,
          MediaQuery.of(context).viewInsets.bottom + Space.xl,
        ),
        child: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(height: 180, child: LoadingState(message: "L'IA prépare l'explication…"));
            }
            if (snapshot.hasError) {
              return SizedBox(
                height: 260,
                child: ErrorState(
                  title: "Explication indisponible",
                  error: snapshot.error.toString(),
                  onRetry: () => setState(() => _future = _fetch()),
                ),
              );
            }
            final explication = snapshot.data!["explication"] as String? ?? "";
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lightbulb_outline, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: Space.sm),
                      Text("Explication", style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: Space.md),
                  MarkdownBody(data: explication),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _QuizFinishedView extends StatelessWidget {
  final List<dynamic> questions;
  final bool soumissionEnCours;
  final Map<String, dynamic>? resultat;
  final String? erreur;
  final VoidCallback onRetrySoumission;
  final VoidCallback onRestart;
  final VoidCallback onClose;

  const _QuizFinishedView({
    required this.questions,
    required this.soumissionEnCours,
    required this.resultat,
    required this.erreur,
    required this.onRetrySoumission,
    required this.onRestart,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    if (soumissionEnCours) {
      return const LoadingState(message: "Calcul de ta note…");
    }
    if (erreur != null || resultat == null) {
      return ErrorState(
        title: "Impossible d'envoyer tes réponses",
        error: erreur ?? "",
        onRetry: onRetrySoumission,
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final status = StatusColors.of(context);
    final text = Theme.of(context).textTheme;
    final score = (resultat!["score"] as num).toDouble();
    final corrections = (resultat!["corrections"] as List<dynamic>? ?? []);
    final correctionsParQuestion = {
      for (final c in corrections) (c as Map<String, dynamic>)["question_id"]: c,
    };

    final (Color couleur, IconData icone, String message) = score >= 14
        ? (status.success, Icons.emoji_events_outlined, "Excellent travail !")
        : score >= 10
            ? (scheme.primary, Icons.thumb_up_alt_outlined, "C'est la moyenne, continue comme ça.")
            : (status.warning, Icons.trending_up, "Revois les explications et réessaie.");

    return ResponsiveContent(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Space.page, Space.lg, Space.page, Space.xl),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(Space.xl),
              child: Column(
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.6, end: 1.0),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.elasticOut,
                    builder: (context, s, child) => Transform.scale(scale: s, child: child),
                    child: Icon(icone, size: 56, color: couleur),
                  ),
                  const SizedBox(height: Space.md),
                  Text(
                    "${score.toStringAsFixed(1).replaceAll('.', ',')} / 20",
                    style: text.headlineSmall?.copyWith(fontSize: 34, color: couleur),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    "${resultat!["nombre_correctes"]} bonnes réponses sur ${resultat!["nombre_questions"]}",
                    style: text.bodyMedium,
                  ),
                  const SizedBox(height: Space.xs),
                  Text(message, style: text.bodySmall, textAlign: TextAlign.center),
                  const SizedBox(height: Space.lg),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onRestart,
                          icon: const Icon(Icons.refresh),
                          label: const Text("Recommencer"),
                        ),
                      ),
                      const SizedBox(width: Space.sm),
                      Expanded(child: FilledButton(onPressed: onClose, child: const Text("Terminer"))),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.lg),
          Text("Correction détaillée", style: text.titleMedium),
          const SizedBox(height: Space.sm),
          ...questions.asMap().entries.map((entry) {
            final qMap = entry.value as Map<String, dynamic>;
            final correction = correctionsParQuestion[qMap["id"]];
            final correcte = correction?["correcte"] == true;
            final bonne = correction?["bonne_option_texte"] as String?;
            final explication = correction?["explication"] as String?;
            return Card(
              margin: const EdgeInsets.only(bottom: Space.sm),
              child: Padding(
                padding: const EdgeInsets.all(Space.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          correcte ? Icons.check_circle : Icons.cancel,
                          color: correcte ? status.success : scheme.error,
                          size: 20,
                        ),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Text("${entry.key + 1}. ${qMap["enonce"] ?? ""}", style: text.titleSmall),
                        ),
                      ],
                    ),
                    if (!correcte && bonne != null) ...[
                      const SizedBox(height: Space.sm),
                      Pill.success(context, "Bonne réponse : $bonne", icon: Icons.check),
                    ],
                    if (explication != null && explication.isNotEmpty) ...[
                      const SizedBox(height: Space.sm),
                      Text(explication, style: text.bodySmall),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
