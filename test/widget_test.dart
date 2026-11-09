import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:examia_app/theme/app_theme.dart';
import 'package:examia_app/widgets/ui_kit.dart';

void main() {
  test('formaterCoefficient', () {
    expect(formaterCoefficient('2.0'), '2');
    expect(formaterCoefficient(1.5), '1,5');
    expect(pluriel(1, 'question'), '1 question');
    expect(pluriel(3, 'question'), '3 questions');
  });

  testWidgets('ListCard affiche titre et sous-titre', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: const Scaffold(
        body: ListCard(icon: Icons.school, title: 'Terminale', subtitle: 'Voir les séries'),
      ),
    ));
    expect(find.text('Terminale'), findsOneWidget);
    expect(find.text('Voir les séries'), findsOneWidget);
  });
}
