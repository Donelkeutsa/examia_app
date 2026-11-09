import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../utils/erreurs.dart';

/// Volet "Faire corriger ma réponse" : l'élève tape une réponse et/ou
/// joint une photo de sa copie manuscrite, l'IA renvoie une correction.
///
/// Peut être utilisé de deux façons : en autonome (sujetId null, ex.
/// depuis l'onglet IA principal), ou rattaché à un ancien sujet précis
/// (sujetId fourni, ex. depuis la liste des sujets d'une matière) —
/// dans ce cas l'IA reçoit le contexte exact du sujet pour corriger.
class CorrectionPanel extends StatefulWidget {
  final int? sujetId;
  final String? contextLabel;

  const CorrectionPanel({super.key, this.sujetId, this.contextLabel});

  @override
  State<CorrectionPanel> createState() => _CorrectionPanelState();
}

class _CorrectionPanelState extends State<CorrectionPanel> {
  final _texteController = TextEditingController();
  String? _imagePath;
  bool _envoiEnCours = false;
  String? _erreur;
  String? _correction;
  Map<String, dynamic>? _quota;

  @override
  void initState() {
    super.initState();
    _chargerQuota();
  }

  Future<void> _chargerQuota() async {
    try {
      final quota = await ApiService.fetchQuota();
      if (mounted) setState(() => _quota = quota);
    } catch (_) {
      // Silencieux : l'indicateur de quota est une aide, pas un
      // pré-requis pour utiliser la fonctionnalité.
    }
  }

  Future<void> _choisirImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 85);
    if (picked != null) {
      setState(() => _imagePath = picked.path);
    }
  }

  void _proposerSourceImage() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text("Prendre une photo"),
              onTap: () {
                Navigator.pop(context);
                _choisirImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text("Choisir depuis la galerie"),
              onTap: () {
                Navigator.pop(context);
                _choisirImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _envoyer() async {
    final texte = _texteController.text.trim();
    if (texte.isEmpty && _imagePath == null) {
      setState(
        () => _erreur = "Ajoute du texte ou une photo avant d'envoyer.",
      );
      return;
    }

    setState(() {
      _envoiEnCours = true;
      _erreur = null;
      _correction = null;
    });

    try {
      final result = await ApiService.submitCorrection(
        sujetId: widget.sujetId,
        texteReponse: texte.isEmpty ? null : texte,
        imagePath: _imagePath,
      );
      setState(() {
        _correction = result["correction"] as String?;
        _quota = result["quota"] as Map<String, dynamic>?;
      });
    } catch (e) {
      setState(() => _erreur = messageErreurLisible(e));
    } finally {
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  void _recommencer() {
    setState(() {
      _texteController.clear();
      _imagePath = null;
      _correction = null;
      _erreur = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final quotaEpuise = _quota != null && _quota!["restant"] == 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.contextLabel != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "Sujet : ${widget.contextLabel}",
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSecondaryContainer,
                  fontSize: 12,
                ),
              ),
            ),
          if (_quota != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                "${_quota!["restant"]} correction(s)/question(s) IA "
                "restantes aujourd'hui.",
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          if (_correction == null) ...[
            TextField(
              controller: _texteController,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: "Ta réponse (facultatif si tu ajoutes une photo)",
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            if (_imagePath != null)
              Stack(
                alignment: Alignment.topRight,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(_imagePath!),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  IconButton(
                    icon: const CircleAvatar(
                      child: Icon(Icons.close, size: 18),
                    ),
                    onPressed: () => setState(() => _imagePath = null),
                  ),
                ],
              )
            else
              OutlinedButton.icon(
                onPressed: _proposerSourceImage,
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text("Ajouter une photo de ma copie"),
              ),
            const SizedBox(height: 16),
            if (_erreur != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _erreur!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            FilledButton.icon(
              onPressed: (_envoiEnCours || quotaEpuise) ? null : _envoyer,
              icon: _envoiEnCours
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(
                quotaEpuise
                    ? "Quota atteint pour aujourd'hui"
                    : (_envoiEnCours
                          ? "Envoi en cours..."
                          : "Envoyer pour correction"),
              ),
            ),
          ] else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.fact_check_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Correction",
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(_correction!),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _recommencer,
              icon: const Icon(Icons.refresh),
              label: const Text("Faire corriger une autre réponse"),
            ),
          ],
        ],
      ),
    );
  }

  @override
  void dispose() {
    _texteController.dispose();
    super.dispose();
  }
}