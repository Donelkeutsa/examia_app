import 'package:flutter/material.dart';

/// Avatar circulaire coloré affichant l'initiale de l'email du
/// compte — comme sur la plupart des plateformes (Gmail, etc.). La
/// couleur est déterministe (dérivée de l'email) : un même compte a
/// toujours la même couleur d'un lancement à l'autre.
class AccountAvatar extends StatelessWidget {
  final String? email;
  final double radius;

  const AccountAvatar({super.key, required this.email, this.radius = 24});

  static const _couleurs = [
    Color(0xFFEF5350),
    Color(0xFFAB47BC),
    Color(0xFF5C6BC0),
    Color(0xFF29B6F6),
    Color(0xFF26A69A),
    Color(0xFF9CCC65),
    Color(0xFFFFA726),
    Color(0xFFFF7043),
  ];

  Color _couleurPour(String texte) {
    final somme = texte.codeUnits.fold<int>(0, (acc, c) => acc + c);
    return _couleurs[somme % _couleurs.length];
  }

  @override
  Widget build(BuildContext context) {
    final e = email;
    final initiale = (e != null && e.isNotEmpty) ? e[0].toUpperCase() : "?";
    final couleur = _couleurPour(e ?? "?");

    return CircleAvatar(
      radius: radius,
      backgroundColor: couleur,
      child: Text(
        initiale,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.8,
        ),
      ),
    );
  }
}