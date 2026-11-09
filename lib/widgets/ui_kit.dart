import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Titre d'AppBar sur deux lignes : un titre court (jamais coupé au
/// milieu d'un mot important) et un sous-titre de contexte plus petit.
/// Remplace les titres composés « Matière — Série Classe » qui
/// débordaient sur les petits écrans.
class AppBarTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const AppBarTitle(this.title, {super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleMedium),
        if (subtitle != null && subtitle!.isNotEmpty)
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall,
          ),
      ],
    );
  }
}

/// Pastille d'information (coefficient, nombre de questions, statut).
class Pill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? background;
  final Color? foreground;

  const Pill(this.label, {super.key, this.icon, this.background, this.foreground});

  /// Pastille verte (« Corrigé vérifié », « Terminée »…).
  factory Pill.success(BuildContext context, String label, {IconData? icon}) {
    final s = StatusColors.of(context);
    return Pill(label, icon: icon, background: s.successContainer, foreground: s.onSuccessContainer);
  }

  /// Pastille orange (« En attente », quota bas…).
  factory Pill.warning(BuildContext context, String label, {IconData? icon}) {
    final s = StatusColors.of(context);
    return Pill(label, icon: icon, background: s.warningContainer, foreground: s.onWarningContainer);
  }

  /// Pastille rouge (« Erreur »).
  factory Pill.error(BuildContext context, String label, {IconData? icon}) {
    final c = Theme.of(context).colorScheme;
    return Pill(label, icon: icon, background: c.errorContainer, foreground: c.onErrorContainer);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = background ?? scheme.primaryContainer;
    final fg = foreground ?? scheme.onPrimaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(Radii.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte de liste unique pour tous les écrans : icône dans un cercle
/// teinté, titre sur deux lignes au plus, sous-titre, pastilles, et une
/// zone d'actions à droite. Toute la carte est cliquable (effet d'encre
/// Material, lisible par les lecteurs d'écran).
class ListCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final List<Widget> pills;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconBackground;
  final Color? iconColor;

  const ListCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.pills = const [],
    this.trailing,
    this.onTap,
    this.iconBackground,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.md, Space.sm, Space.md),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: iconBackground ?? scheme.primaryContainer,
                child: Icon(icon, color: iconColor ?? scheme.onPrimaryContainer),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodySmall),
                    ],
                    if (pills.isNotEmpty) ...[
                      const SizedBox(height: Space.sm),
                      Wrap(spacing: Space.sm, runSpacing: Space.xs, children: pills),
                    ],
                  ],
                ),
              ),
              trailing ??
                  (onTap != null
                      ? Padding(
                          padding: const EdgeInsets.only(left: Space.xs),
                          child: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
                        )
                      : const SizedBox.shrink()),
            ],
          ),
        ),
      ),
    );
  }
}

/// En-tête de section dans une liste (« Tes classes », « Sujets »…).
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  const SectionHeader(this.title, {super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.page, Space.lg, Space.page, Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleMedium),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle!, style: text.bodySmall),
          ],
        ],
      ),
    );
  }
}

/// Formate un coefficient venu de l'API (« 2.0 », 2, « 1.5 ») en « 2 »
/// ou « 1,5 » à la française.
String formaterCoefficient(dynamic valeur) {
  final n = num.tryParse(valeur?.toString() ?? '');
  if (n == null) return valeur?.toString() ?? '';
  if (n == n.roundToDouble()) return n.toInt().toString();
  return n.toString().replaceAll('.', ',');
}

/// « 1 question » / « 12 questions ».
String pluriel(int n, String singulier, [String? pluriel]) =>
    "$n ${n > 1 ? (pluriel ?? '${singulier}s') : singulier}";
