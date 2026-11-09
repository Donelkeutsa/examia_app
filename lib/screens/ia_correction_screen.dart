import 'package:flutter/material.dart';
import '../widgets/correction_panel.dart';

/// Écran de correction IA rattaché à un sujet précis — poussé depuis
/// SujetsListScreen via le bouton "Faire corriger". Contrairement au
/// volet Correction de l'onglet IA principal (autonome), la
/// soumission est ici liée au Sujet, ce qui donne à l'IA le contexte
/// exact de l'épreuve pour corriger.
class IaCorrectionScreen extends StatelessWidget {
  final int sujetId;
  final String contextLabel;

  const IaCorrectionScreen({
    super.key,
    required this.sujetId,
    required this.contextLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Faire corriger ma réponse")),
      body: CorrectionPanel(sujetId: sujetId, contextLabel: contextLabel),
    );
  }
}