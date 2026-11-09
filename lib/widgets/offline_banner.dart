import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Bandeau affiché quand les données viennent du cache local : l'élève
/// sait qu'il consulte une version déjà téléchargée.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: Space.page, vertical: Space.sm),
        color: scheme.tertiaryContainer,
        child: Row(
          children: [
            Icon(Icons.cloud_off_outlined, size: 18, color: scheme.onTertiaryContainer),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(
                "Hors ligne — tu consultes les données déjà téléchargées.",
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onTertiaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
