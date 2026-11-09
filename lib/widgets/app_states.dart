import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/erreurs.dart';

/// États réutilisables (chargement / vide / erreur) pour tous les
/// écrans qui chargent des données depuis l'API.

class LoadingState extends StatelessWidget {
  final String? message;

  const LoadingState({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            if (message != null) ...[
              const SizedBox(height: Space.lg),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Liste vide : un titre, une phrase d'explication, et une action
/// seulement si elle a un sens (pas de « Réessayer » sur une liste
/// simplement vide).
class EmptyState extends StatelessWidget {
  final String message;
  final String? title;
  final IconData icon;
  final VoidCallback? onRetry;
  final String retryLabel;

  const EmptyState({
    super.key,
    required this.message,
    this.title,
    this.icon = Icons.inbox_outlined,
    this.onRetry,
    this.retryLabel = "Actualiser",
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: scheme.primaryContainer,
              child: Icon(icon, size: 30, color: scheme.onPrimaryContainer),
            ),
            const SizedBox(height: Space.lg),
            if (title != null) ...[
              Text(title!, textAlign: TextAlign.center, style: text.titleMedium),
              const SizedBox(height: Space.xs),
            ],
            Text(message, textAlign: TextAlign.center, style: text.bodyMedium),
            if (onRetry != null) ...[
              const SizedBox(height: Space.lg),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(retryLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  final String title;

  const ErrorState({
    super.key,
    required this.error,
    required this.onRetry,
    this.title = "Chargement impossible",
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: scheme.errorContainer,
              child: Icon(Icons.wifi_off_rounded, size: 30, color: scheme.onErrorContainer),
            ),
            const SizedBox(height: Space.lg),
            Text(title, textAlign: TextAlign.center, style: text.titleMedium),
            const SizedBox(height: Space.xs),
            Text(
              messageErreurLisible(error),
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
            const SizedBox(height: Space.lg),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text("Réessayer"),
            ),
          ],
        ),
      ),
    );
  }
}

/// Message en ligne (succès / erreur / info) : même forme partout,
/// avec icône, pour qu'une erreur soit aussi visible qu'un succès.
enum MessageKind { success, error, info }

class InlineMessage extends StatelessWidget {
  final String message;
  final MessageKind kind;

  const InlineMessage({super.key, required this.message, this.kind = MessageKind.info});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = StatusColors.of(context);
    final (Color bg, Color fg, IconData icon) = switch (kind) {
      MessageKind.success => (
          status.successContainer,
          status.onSuccessContainer,
          Icons.check_circle_outline,
        ),
      MessageKind.error => (
          scheme.errorContainer,
          scheme.onErrorContainer,
          Icons.error_outline,
        ),
      MessageKind.info => (
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
          Icons.info_outline,
        ),
    };
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
