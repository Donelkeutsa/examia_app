import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/chat_panel.dart';
import '../widgets/ui_kit.dart';
import 'ia_chat_screen.dart';

/// Onglet « Assistant » : discussion libre avec l'IA (questions et
/// photo de copie dans le même fil). Le tiroir donne accès au compte
/// et aux conversations précédentes — plus de doublons avec les
/// onglets Quiz et Corrections.
class IaHubScreen extends StatelessWidget {
  const IaHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppBarTitle("Assistant IA", subtitle: "Questions libres et corrections")),
      drawer: const AppDrawer(extra: _Conversations()),
      body: const ChatPanel(),
    );
  }
}

class _Conversations extends StatefulWidget {
  const _Conversations();

  @override
  State<_Conversations> createState() => _ConversationsState();
}

class _ConversationsState extends State<_Conversations> {
  late final Future<List<dynamic>> _future = ApiService.fetchConversations();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.add_comment_outlined),
          title: const Text("Nouvelle discussion"),
          onTap: () => Navigator.of(context).pop(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.page, Space.sm, Space.page, Space.xs),
          child: Text("Conversations précédentes", style: text.labelMedium),
        ),
        Expanded(
          child: FutureBuilder<List<dynamic>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(Space.page),
                  child: Text("Impossible de charger l'historique.", style: text.bodySmall),
                );
              }
              final conversations = snapshot.data!;
              if (conversations.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(Space.page),
                  child: Text("Aucune conversation pour l'instant.", style: text.bodySmall),
                );
              }
              return ListView.builder(
                itemCount: conversations.length,
                itemBuilder: (context, index) {
                  final c = conversations[index] as Map<String, dynamic>;
                  final estSujet = c["sujet_id"] != null;
                  return ListTile(
                    dense: true,
                    leading: Icon(estSujet ? Icons.description_outlined : Icons.chat_bubble_outline),
                    title: Text(
                      c["label"] as String? ?? "Discussion",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      c["dernier_message"] as String? ?? "",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => IaChatScreen(
                            sujetId: c["sujet_id"] as int?,
                            questionId: c["question_id"] as int?,
                            contextLabel: c["label"] as String?,
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
