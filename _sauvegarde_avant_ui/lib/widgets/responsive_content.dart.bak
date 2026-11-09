import 'package:flutter/material.dart';

/// Empêche le contenu de s'étaler sur toute la largeur quand l'app
/// tourne en fenêtre Windows/desktop large — centre une colonne de
/// largeur raisonnable, comme une vraie app plutôt qu'une page web
/// étirée. Sur mobile (écran étroit), ça n'a aucun effet visible :
/// maxWidth n'est jamais atteint.
class ResponsiveContent extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth = 640,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}