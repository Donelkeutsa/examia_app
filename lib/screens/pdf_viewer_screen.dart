import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_states.dart';
import '../widgets/ui_kit.dart';

/// Affiche un sujet PDF dans l'application. Le fichier est téléchargé
/// une fois puis réutilisé depuis le dossier temporaire du téléphone.
class PdfViewerScreen extends StatefulWidget {
  final String url;
  final String titre;

  const PdfViewerScreen({super.key, required this.url, required this.titre});

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  String? _cheminLocal;
  String? _erreur;
  int _page = 0;
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _telecharger();
  }

  Future<void> _telecharger() async {
    setState(() => _erreur = null);
    try {
      final dossierTemp = await getTemporaryDirectory();
      final nomFichier = widget.url.split('/').last.split('?').first;
      final fichier = File("${dossierTemp.path}/$nomFichier");

      // Déjà téléchargé lors d'une ouverture précédente : pas de réseau.
      if (!await fichier.exists() || await fichier.length() == 0) {
        final response = await http.get(Uri.parse(widget.url)).timeout(const Duration(seconds: 30));
        if (response.statusCode != 200) {
          throw Exception("Téléchargement impossible (${response.statusCode}).");
        }
        await fichier.writeAsBytes(response.bodyBytes);
      }
      if (!mounted) return;
      setState(() => _cheminLocal = fichier.path);
    } catch (e) {
      if (!mounted) return;
      setState(() => _erreur = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final parts = widget.titre.split(' — ');
    return Scaffold(
      appBar: AppBar(
        title: AppBarTitle(
          parts.length > 1 ? parts.sublist(1).join(' — ') : widget.titre,
          subtitle: parts.length > 1 ? parts.first : null,
        ),
        actions: [
          if (_total > 0)
            Padding(
              padding: const EdgeInsets.only(right: Space.lg),
              child: Center(child: Pill("${_page + 1} / $_total")),
            ),
        ],
      ),
      body: _erreur != null
          ? ErrorState(title: "Impossible d'afficher ce sujet", error: _erreur!, onRetry: _telecharger)
          : _cheminLocal == null
              ? const LoadingState(message: "Téléchargement du sujet…")
              : PDFView(
                  filePath: _cheminLocal!,
                  enableSwipe: true,
                  swipeHorizontal: false,
                  autoSpacing: true,
                  pageFling: true,
                  onRender: (pages) => setState(() => _total = pages ?? 0),
                  onPageChanged: (page, total) => setState(() {
                    _page = page ?? 0;
                    _total = total ?? _total;
                  }),
                ),
    );
  }
}
