import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_states.dart';
import '../widgets/responsive_content.dart';
import '../widgets/ui_kit.dart';
import 'ia_chat_screen.dart';
import 'pdf_viewer_screen.dart';

/// Anciens sujets (PDF) d'une matière. Deux actions nommées par sujet :
/// lire le PDF, ou le faire corriger par l'IA. Pas de mode hors ligne
/// ici : le PDF est téléchargé à l'ouverture.
class SujetsListScreen extends StatefulWidget {
  final int classeId;
  final int serieId;
  final int matiereId;
  final String matiereNom;

  const SujetsListScreen({
    super.key,
    required this.classeId,
    required this.serieId,
    required this.matiereId,
    required this.matiereNom,
  });

  @override
  State<SujetsListScreen> createState() => _SujetsListScreenState();
}

class _SujetsListScreenState extends State<SujetsListScreen> {
  late Future<List<dynamic>> _sujetsFuture;

  @override
  void initState() {
    super.initState();
    _sujetsFuture = _charger();
  }

  Future<List<dynamic>> _charger() => ApiService.fetchSujets(
        classeId: widget.classeId,
        serieId: widget.serieId,
        matiereId: widget.matiereId,
      );

  Future<void> _refresh() async {
    final f = _charger();
    setState(() => _sujetsFuture = f);
    try {
      await f;
    } catch (_) {}
  }

  void _ouvrirPdf(String url, String titre) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PdfViewerScreen(url: url, titre: titre)),
    );
  }

  void _faireCorriger(int sujetId, String label) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => IaChatScreen(sujetId: sujetId, contextLabel: label, titre: "Corriger un sujet"),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: AppBarTitle("Anciens sujets", subtitle: widget.matiereNom)),
      body: FutureBuilder<List<dynamic>>(
        future: _sujetsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState();
          }
          if (snapshot.hasError) {
            return ErrorState(error: snapshot.error.toString(), onRetry: _refresh);
          }
          final sujets = snapshot.data!;
          if (sujets.isEmpty) {
            return EmptyState(
              icon: Icons.picture_as_pdf_outlined,
              title: "Aucun sujet pour cette matière",
              message: "De nouveaux sujets sont ajoutés régulièrement.",
              onRetry: _refresh,
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ResponsiveContent(
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: Space.md),
                itemCount: sujets.length,
                itemBuilder: (context, index) {
                  final s = sujets[index] as Map<String, dynamic>;
                  final session = s["session"] as String? ?? "";
                  final annee = s["annee"]?.toString() ?? "";
                  final url = s["fichier_sujet"] as String?;
                  final verifie = s["corrige_verifie"] == true;
                  final titre = "${_libelleSession(session)} $annee".trim();
                  final label = "${widget.matiereNom} — $titre";
                  return _SujetCard(
                    titre: titre,
                    verifie: verifie,
                    onLire: url == null ? null : () => _ouvrirPdf(url, label),
                    onCorriger: () => _faireCorriger(s["id"] as int, label),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  static String _libelleSession(String code) => switch (code) {
        "BAC" => "Baccalauréat",
        "PROBATOIRE" => "Probatoire",
        _ => code,
      };
}

class _SujetCard extends StatelessWidget {
  final String titre;
  final bool verifie;
  final VoidCallback? onLire;
  final VoidCallback onCorriger;

  const _SujetCard({
    required this.titre,
    required this.verifie,
    required this.onLire,
    required this.onCorriger,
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
                  backgroundColor: scheme.tertiaryContainer,
                  child: Icon(Icons.description_outlined, color: scheme.onTertiaryContainer, size: 20),
                ),
                const SizedBox(width: Space.md),
                Expanded(child: Text(titre, style: text.titleSmall)),
                if (verifie) Pill.success(context, "Corrigé vérifié", icon: Icons.verified_outlined),
              ],
            ),
            const SizedBox(height: Space.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onLire,
                    icon: const Icon(Icons.chrome_reader_mode_outlined, size: 18),
                    label: const Text("Lire"),
                  ),
                ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onCorriger,
                    icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                    label: const Text("Faire corriger"),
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
