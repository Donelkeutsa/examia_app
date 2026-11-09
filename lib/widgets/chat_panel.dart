import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:image_picker/image_picker.dart';
import '../screens/pdf_viewer_screen.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/erreurs.dart';
import 'app_states.dart';
import 'responsive_content.dart';
import 'ui_kit.dart';

/// Conversation IA unifiée façon ChatGPT : un seul fil où l'élève peut
/// à la fois poser des questions libres ET joindre une photo/taper une
/// réponse à faire corriger — le tout apparaît dans la même liste de
/// messages, sans écran séparé.
///
/// Soit libre (aucun contexte, [sujetId] et [questionId] tous deux
/// null), soit rattaché à un sujet ou une question de quiz précis —
/// dans ce cas, ce fil de discussion est séparé côté serveur des
/// autres fils du même appareil.
class ChatPanel extends StatefulWidget {
  final int? sujetId;
  final int? questionId;
  final String? contextLabel;

  const ChatPanel({
    super.key,
    this.sujetId,
    this.questionId,
    this.contextLabel,
  });

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  List<dynamic> _messages = [];
  bool _chargementInitial = true;
  bool _envoiEnCours = false;
  String? _erreur;
  Map<String, dynamic>? _quota;
  String? _imageAJoindre;
  String? _sujetPdfUrl;

  @override
  void initState() {
    super.initState();
    _charger();
    if (widget.sujetId != null) {
      _chargerSujetPdf();
    }
  }

  Future<void> _chargerSujetPdf() async {
    try {
      final sujet = await ApiService.fetchSujetDetail(widget.sujetId!);
      if (!mounted) return;
      setState(() => _sujetPdfUrl = sujet["fichier_sujet"] as String?);
    } catch (_) {
      // Silencieux : le bouton "Voir le sujet" n'apparaît simplement
      // pas si on n'a pas réussi à récupérer l'URL — la conversation
      // reste utilisable sans ça.
    }
  }

  void _ouvrirSujetPdf() {
    if (_sujetPdfUrl == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfViewerScreen(
          url: _sujetPdfUrl!,
          titre: widget.contextLabel ?? "Sujet",
        ),
      ),
    );
  }

  Future<void> _charger() async {
    try {
      final historique = await ApiService.fetchChatHistory(
        sujetId: widget.sujetId,
        questionId: widget.questionId,
      );
      final quota = await ApiService.fetchQuota();
      if (!mounted) return;
      setState(() {
        _messages = historique;
        _quota = quota;
        _chargementInitial = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = messageErreurLisible(e);
        _chargementInitial = false;
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _joindrePhoto(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 85);
    if (picked != null) {
      setState(() => _imageAJoindre = picked.path);
    }
  }

  void _proposerSourcePhoto() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text("Prendre une photo de ma copie"),
              onTap: () {
                Navigator.pop(context);
                _joindrePhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text("Choisir depuis la galerie"),
              onTap: () {
                Navigator.pop(context);
                _joindrePhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _envoyer() async {
    final texte = _messageController.text.trim();
    final image = _imageAJoindre;
    if (texte.isEmpty && image == null) return;

    final quotaEpuise = _quota != null && _quota!["restant"] == 0;
    if (quotaEpuise) {
      setState(() => _erreur = "Quota quotidien atteint. Réessaie demain.");
      return;
    }

    setState(() {
      _envoiEnCours = true;
      _erreur = null;
      // Affichage optimiste du message de l'élève avant la réponse IA.
      _messages = [
        ..._messages,
        {
          "role": "ELEVE",
          "contenu": texte.isEmpty ? "[Photo de ma réponse]" : texte,
          "image_locale": image,
        },
      ];
    });
    _messageController.clear();
    setState(() => _imageAJoindre = null);
    _scrollToBottom();

    try {
      final Map<String, dynamic> result;
      if (image != null) {
        // Une image est jointe : c'est une demande de correction, pas
        // une simple question — même composer, traitement différent
        // côté serveur, mais le résultat rejoint le même fil.
        result = await ApiService.submitCorrection(
          sujetId: widget.sujetId,
          texteReponse: texte.isEmpty ? null : texte,
          imagePath: image,
        );
        setState(() {
          _messages = [
            ..._messages,
            {"role": "IA", "contenu": result["correction"]},
          ];
        });
      } else {
        result = await ApiService.sendChatMessage(
          message: texte,
          sujetId: widget.sujetId,
          questionId: widget.questionId,
        );
        setState(() {
          _messages = [
            ..._messages,
            {"role": "IA", "contenu": result["reponse"]},
          ];
        });
      }
      setState(() => _quota = result["quota"] as Map<String, dynamic>?);
      _scrollToBottom();
    } catch (e) {
      setState(() => _erreur = messageErreurLisible(e));
    } finally {
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  bool _contexteDeplie = false;

  Widget _bandeauContexte(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final label = widget.contextLabel!;
    final long = label.length > 90;
    return Material(
      color: scheme.primaryContainer,
      child: InkWell(
        onTap: long ? () => setState(() => _contexteDeplie = !_contexteDeplie) : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.page, Space.sm, Space.sm, Space.sm),
          child: Row(
            children: [
              Icon(
                widget.sujetId != null ? Icons.description_outlined : Icons.help_outline,
                size: 18,
                color: scheme.onPrimaryContainer,
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: _contexteDeplie ? 8 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (long)
                Icon(
                  _contexteDeplie ? Icons.expand_less : Icons.expand_more,
                  size: 20,
                  color: scheme.onPrimaryContainer,
                ),
              if (_sujetPdfUrl != null)
                TextButton.icon(
                  onPressed: _ouvrirSujetPdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text("Sujet"),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pastilleQuota(BuildContext context) {
    final restant = (_quota!["restant"] as num?)?.toInt() ?? 0;
    final limite = (_quota!["limite"] as num?)?.toInt();
    final label = limite != null
        ? "$restant / $limite demandes IA restantes aujourd'hui"
        : "${pluriel(restant, 'demande')} IA restante(s) aujourd'hui";
    final pill = restant == 0
        ? Pill.error(context, label, icon: Icons.block)
        : restant <= 2
            ? Pill.warning(context, label, icon: Icons.bolt)
            : Pill(label, icon: Icons.bolt);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.page, Space.sm, Space.page, 0),
      child: Align(alignment: Alignment.centerLeft, child: pill),
    );
  }

  Widget _accueilVide(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final suggestions = widget.sujetId != null
        ? const ["Par où commencer ce sujet ?", "Explique-moi la première question", "Quelle méthode utiliser ?"]
        : const ["Explique-moi une notion", "Donne-moi un exercice", "Comment réviser efficacement ?"];
    return ListView(
      padding: const EdgeInsets.all(Space.xl),
      children: [
        const SizedBox(height: Space.xl),
        Icon(Icons.auto_awesome, size: 40, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: Space.md),
        Text(
          widget.sujetId != null ? "Fais corriger ta copie" : "Pose ta question à l'assistant",
          textAlign: TextAlign.center,
          style: text.titleMedium,
        ),
        const SizedBox(height: Space.xs),
        Text(
          "Écris ta question, ou touche le trombone pour joindre une photo de ta copie.",
          textAlign: TextAlign.center,
          style: text.bodyMedium,
        ),
        const SizedBox(height: Space.lg),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: suggestions
              .map((s) => ActionChip(
                    label: Text(s),
                    onPressed: () => setState(() => _messageController.text = s),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _bulle(BuildContext context, Map m) {
    final scheme = Theme.of(context).colorScheme;
    final isEleve = m["role"] == "ELEVE";
    final imageLocale = m["image_locale"] as String?;
    final contenu = m["contenu"] as String? ?? "";
    final estLeSujet = contenu.startsWith("📄");
    final style = MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
      tableBorder: TableBorder.all(color: scheme.outline, width: 1),
      tableCellsPadding: const EdgeInsets.all(6),
      tableHead: const TextStyle(fontWeight: FontWeight.bold),
    );

    if (estLeSujet) {
      // Le sujet à traiter : cadre pleine largeur, distinct des échanges.
      return Container(
        margin: const EdgeInsets.symmetric(vertical: Space.sm),
        padding: const EdgeInsets.all(Space.lg),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: scheme.primary, width: 1.5),
        ),
        child: MarkdownBody(data: contenu, shrinkWrap: true, styleSheet: style),
      );
    }

    return Align(
      alignment: isEleve ? Alignment.centerRight : Alignment.centerLeft,
      child: LayoutBuilder(
        builder: (context, c) => ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isEleve ? c.maxWidth * 0.82 : c.maxWidth),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: Space.xs),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isEleve ? scheme.primaryContainer : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(Radii.lg),
                topRight: const Radius.circular(Radii.lg),
                bottomLeft: Radius.circular(isEleve ? Radii.lg : Radii.sm),
                bottomRight: Radius.circular(isEleve ? Radii.sm : Radii.lg),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (imageLocale != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(Radii.sm),
                      child: Image.file(File(imageLocale), height: 140, fit: BoxFit.cover),
                    ),
                  ),
                MarkdownBody(data: contenu, shrinkWrap: true, styleSheet: style),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (_chargementInitial) {
      return LoadingState(
        message: widget.sujetId != null
            ? "Préparation du sujet… la première ouverture peut prendre jusqu'à 30 secondes."
            : null,
      );
    }

    final quotaEpuise = _quota != null && _quota!["restant"] == 0;

    return Column(
      children: [
        if (widget.contextLabel != null) _bandeauContexte(context),
        if (_quota != null) _pastilleQuota(context),
        Expanded(
          child: ResponsiveContent(
            maxWidth: 760,
            child: _messages.isEmpty
                ? _accueilVide(context)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(Space.page, Space.md, Space.page, Space.md),
                    itemCount: _messages.length + (_envoiEnCours ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= _messages.length) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: Space.sm),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                                const SizedBox(width: Space.sm),
                                Text("L'IA rédige sa réponse…", style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                        );
                      }
                      return _bulle(context, _messages[index] as Map);
                    },
                  ),
          ),
        ),
        if (_erreur != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.sm),
            child: InlineMessage(message: _erreur!, kind: MessageKind.error),
          ),
        Material(
          color: Theme.of(context).cardTheme.color ?? scheme.surface,
          elevation: 3,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.sm, Space.sm, Space.sm, Space.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_imageAJoindre != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Space.sm, 0, Space.sm, Space.sm),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(Radii.sm),
                            child: Image.file(File(_imageAJoindre!), height: 64, width: 64, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: Space.sm),
                          Expanded(
                            child: Text(
                              "Photo de ta copie jointe — elle sera corrigée par l'IA.",
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          IconButton(
                            tooltip: "Retirer la photo",
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() => _imageAJoindre = null),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: "Joindre une photo de ta copie",
                        onPressed: quotaEpuise ? null : _proposerSourcePhoto,
                        icon: const Icon(Icons.attach_file),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          enabled: !quotaEpuise,
                          minLines: 1,
                          maxLines: 5,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            hintText: quotaEpuise
                                ? "Quota du jour atteint — reviens demain"
                                : (_imageAJoindre != null ? "Ajoute un commentaire (facultatif)" : "Écris ta question…"),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(Radii.lg),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(Radii.lg),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: Space.xs),
                      IconButton.filled(
                        tooltip: "Envoyer",
                        onPressed: (_envoiEnCours || quotaEpuise) ? null : _envoyer,
                        icon: _envoiEnCours
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: scheme.onPrimary),
                              )
                            : const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}