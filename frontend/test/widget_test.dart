import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:genapp_template_frontend/app.dart';
import 'package:genapp_template_frontend/screens/workflow_screen.dart';

void main() {
  testWidgets('affiche le shell template', (tester) async {
    await tester.pumpWidget(const GenappTemplateApp());
    await tester.pumpAndSettle();
    // Le nom une seule fois (audit S175, n° 14) : pas dans la barre du haut de
    // l'Accueil ; ici le modèle n'a pas de logo, le nom s'affiche en titre.
    expect(find.text('GENAPP Template'), findsOneWidget);
    expect(find.byKey(const Key('accueil-titre')), findsOneWidget);
    // Accueil de l'utilisateur final (audit S175, n° 1) : plus de texte
    // technique du modèle, un bouton « Commencer ».
    expect(find.textContaining('Socle invariant'), findsNothing);
    expect(find.text('Commencer'), findsOneWidget);
    expect(find.byKey(const Key('accueil-logo')), findsOneWidget);
    expect(find.text('Workflow'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.byIcon(Icons.bug_report_outlined), findsOneWidget);
    expect(find.text('Signalements'), findsNothing);

    await tester.tap(find.byIcon(Icons.bug_report_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Signalements'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Ajouter capture'),
      find.byType(ListView),
      const Offset(0, -180),
    );
    expect(find.text('Ajouter capture'), findsOneWidget);
    expect(find.text('Prendre photo'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Rattacher à un test'),
      find.byType(ListView),
      const Offset(0, -180),
    );
    expect(find.text('Rattacher à un test'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Envoyer vers APPGEN'),
      find.byType(ListView),
      const Offset(0, -180),
    );
    expect(find.text('Envoyer vers APPGEN'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
  });

  // S136: garde-fou de la topologie (a) sans backend (D-033). Avant le portage
  // Dart du moteur, chaque etape passait par un POST vers le backend et ce test
  // echouait des le premier noeud avec une URL injoignable.
  testWidgets('le parcours se deroule avec un backend injoignable', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WorkflowScreen(backendUrl: 'http://127.0.0.1:9'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Erreur runtime'), findsNothing);
    expect(find.text('Bienvenue'), findsOneWidget);

    await tester.tap(find.text('Étape réalisée, continuer'));
    await tester.pumpAndSettle();

    expect(
      find.text('Quel domaine métier cible cette GENAPP ?'),
      findsOneWidget,
    );
    expect(find.textContaining('Erreur runtime'), findsNothing);

    // Présentation GENAPP (audit S175) : barre d'avancement, pas d'en-tête ni
    // de type d'étape ; « Étape précédente » ramène à l'étape d'avant.
    expect(find.byKey(const Key('barre-avancement')), findsOneWidget);
    expect(find.textContaining('Statut'), findsNothing);
    expect(find.text('Question'), findsNothing);
    await tester.tap(find.byKey(const Key('etape-precedente')));
    await tester.pumpAndSettle();
    expect(find.text('Bienvenue'), findsOneWidget);
    expect(find.byKey(const Key('etape-precedente')), findsNothing);
  });
}
