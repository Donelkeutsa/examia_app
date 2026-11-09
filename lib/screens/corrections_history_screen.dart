import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/app_states.dart';
import '../widgets/responsive_content.dart';
import '../widgets/ui_kit.dart';

/// Onglet « Corrections » : chaque réponse soumise à l'IA avec sa date,
/// son statut et la correction mise en forme (Markdown).
class CorrectionsHistoryScreen extends StatefulWidget {
  const CorrectionsHistoryScreen({super.key});

  @override
  State<CorrectionsHistoryScreen> createState() => _CorrectionsHistoryScreenState();
}

class _CorrectionsHistoryScreenState extends State<CorrectionsHistoryScreen> {
  late Future<List<dynamic>> _correctionsFuture;

  @override
  void initState() {
    super.initState();
    _correctionsFuture = ApiService.fetchCorrections();
  }

  Future<void> _refresh() async {
    final f = ApiService.fetchCorrections();
    setState(() => _correctionsFuture = f);
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppBarTitle("Corrections", subtitle: "Tes copies corrigées par l'IA")),
      drawer: const AppDrawer(),
      body: FutureBuilder<List<dynamic>>(
        future: _correctionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState();
          }
          if (snapshot.hasError) {
            return ErrorState(error: snapshot.error.toString(), onRetry: _refresh);
          }
          final corrections = snapshot.data!;
          if (corrections.isEmpty) {
            return EmptyState(
              icon: Icons.fact_check_outlined,
              title: "Aucune correction pour l'instant",
              message: "Ouvre un ancien sujet et touche « Faire corriger » pour envoyer ta copie à l'IA.",
              onRetry: _refresh,
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ResponsiveContent(
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: Space.md),
                itemCount: corrections.length,
                itemBuilder: (context, index) =>
                    _CorrectionCard(data: corrections[index] as Map<String, dynamic>),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CorrectionCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const _CorrectionCard({required this.data});

  static String _date(dynamic v) {
    final d = DateTime.tryParse(v?.toString() ?? '')?.toLocal();
    if (d == null) return '';
    const mois = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return "${d.day} ${mois[d.month - 1]} ${d.year} à $h:$m";
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final label = (data["sujet_label"] as String?) ?? "Réponse sans sujet";
    final correction = data["correction_ia"] as String? ?? "";
    final texteReponse = data["texte_reponse"] as String?;
    final aImage = data["a_une_image"] == true;
    final statut = data["statut"] as String?;

    final Widget pastille = switch (statut) {
      "TERMINEE" => Pill.success(context, "Corrigée", icon: Icons.check),
      "ERREUR" => Pill.error(context, "Échec", icon: Icons.error_outline),
      _ => Pill.warning(context, "En attente", icon: Icons.schedule),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.xs),
          childrenPadding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
          leading: CircleAvatar(
            radius: 20,
            backgroundColor: scheme.primaryContainer,
            child: Icon(aImage ? Icons.photo_outlined : Icons.edit_note, color: scheme.onPrimaryContainer, size: 20),
          ),
          title: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.titleSmall),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: Space.xs),
            child: Wrap(
              spacing: Space.sm,
              runSpacing: Space.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [pastille, Text(_date(data["date_creation"]), style: text.bodySmall)],
            ),
          ),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (texteReponse != null && texteReponse.isNotEmpty) ...[
              Text("Ta réponse", style: text.labelLarge),
              const SizedBox(height: Space.xs),
              Text(texteReponse, maxLines: 6, overflow: TextOverflow.ellipsis, style: text.bodySmall),
              const SizedBox(height: Space.md),
            ] else if (aImage) ...[
              Text("Photo de ta copie envoyée", style: text.bodySmall),
              const SizedBox(height: Space.md),
            ],
            Text("Correction", style: text.labelLarge),
            const SizedBox(height: Space.xs),
            if (correction.isEmpty)
              Text("Pas de correction disponible.", style: text.bodySmall)
            else
              MarkdownBody(data: correction, shrinkWrap: true),
          ],
        ),
      ),
    );
  }
}
