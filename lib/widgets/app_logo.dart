import 'package:flutter/material.dart';

/// Logo ExamIA affiché en haut de l'application — bascule
/// automatiquement entre la version claire et la version sombre
/// selon le thème actif (clair/sombre/système).
class AppLogo extends StatelessWidget {
  final double height;

  const AppLogo({super.key, this.height = 32});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      isDark
          ? 'assets/branding/logo_sombre.jpg'
          : 'assets/branding/logo_claire.png',
      height: height,
      fit: BoxFit.contain,
    );
  }
}