import 'package:flutter/material.dart';
import '../widgets/chat_panel.dart';
import '../widgets/ui_kit.dart';

/// Discussion IA rattachée à un contexte précis : un sujet (« Corriger
/// un sujet ») ou une question de quiz (« Poser une question »). Le fil
/// est séparé, côté serveur, de la discussion libre de l'onglet
/// Assistant.
class IaChatScreen extends StatelessWidget {
  final int? sujetId;
  final int? questionId;
  final String? contextLabel;
  final String? titre;

  const IaChatScreen({
    super.key,
    this.sujetId,
    this.questionId,
    this.contextLabel,
    this.titre,
  });

  @override
  Widget build(BuildContext context) {
    final t = titre ?? (sujetId != null ? "Corriger un sujet" : "Poser une question");
    return Scaffold(
      appBar: AppBar(title: AppBarTitle(t, subtitle: "Assistant IA")),
      body: ChatPanel(
        sujetId: sujetId,
        questionId: questionId,
        contextLabel: contextLabel,
      ),
    );
  }
}
