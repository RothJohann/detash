import 'package:appgen_graph_runtime/appgen_graph_runtime.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// S137 : une GENAPP ajoute ses produits sous les consignes d'une étape action
/// et dans la fin du parcours, avant les boutons.
GraphRuntimePayload _payload(Map<String, dynamic> node, {bool fin = false}) {
  return GraphRuntimePayload(
    graphId: 'g',
    isFinished: fin,
    state: GraphRuntimeState(
      graphId: 'g',
      currentNodeId: node['id'] as String,
      answers: <String, dynamic>{},
      history: <String>[],
      isFinished: fin,
      lastTransitionReason: null,
    ),
    currentNode: node,
  );
}

Widget _vue(
  GraphRuntimePayload payload, {
  GraphEndActionsBuilder? action,
  GraphEndActionsBuilder? end,
}) {
  return MaterialApp(
    home: Scaffold(
      body: GraphWorkflowView(
        payload: payload,
        graphTitle: 'Test',
        graphDescription: '',
        projectId: 'p',
        backendUrl: '',
        progress: 0,
        loading: false,
        onAnswer: (value) async {},
        onBack: () async {},
        onRestart: () async {},
        labelById: (id) => id,
        actionContentBuilder: action,
        endContentBuilder: end,
      ),
    ),
  );
}

void main() {
  testWidgets(
      "le contenu d'une étape action s'affiche entre consignes et boutons",
      (tester) async {
    await tester.pumpWidget(_vue(
      _payload({
        'id': 'p_gras',
        'type': 'action',
        'title': 'Matériel : gras',
        'message': 'Prépare.',
        'instructions': ['Du talc'],
        'next': 'fin',
      }),
      action: (context, node, answers) =>
          [Text('Où les trouver ${node['id']}')],
    ));
    final contenu = find.text('Où les trouver p_gras');
    expect(contenu, findsOneWidget);
    final yConsigne = tester.getTopLeft(find.text('Du talc')).dy;
    final yContenu = tester.getTopLeft(contenu).dy;
    final yBouton =
        tester.getTopLeft(find.text('Étape réalisée, continuer')).dy;
    expect(yConsigne < yContenu && yContenu < yBouton, isTrue);
  });

  testWidgets('sans constructeur, une étape action reste inchangée',
      (tester) async {
    await tester.pumpWidget(_vue(_payload({
      'id': 'a',
      'type': 'action',
      'title': 'A',
      'message': 'M',
      'next': 'fin',
    })));
    expect(find.text('Étape réalisée, continuer'), findsOneWidget);
    expect(find.text('Action'), findsOneWidget);
  });

  testWidgets('une étape à lire ne se dit pas réalisée (2026-11-27)',
      (tester) async {
    await tester.pumpWidget(_vue(_payload({
      'id': 'a_intro',
      'type': 'action',
      'lecture': true,
      'title': 'A',
      'message': 'M',
      'next': 'fin',
    })));
    expect(find.text('À lire'), findsOneWidget);
    expect(find.text("J'ai lu, continuer"), findsOneWidget);
    expect(find.text('Action'), findsNothing);
    expect(find.text('Étape réalisée, continuer'), findsNothing);
  });

  testWidgets('le contenu de fin s\'affiche dans la carte de fin',
      (tester) async {
    await tester.pumpWidget(_vue(
      _payload({'id': 'fin', 'type': 'end', 'title': 'Fin', 'summary': 'S'},
          fin: true),
      end: (context, node, answers) => const [Text('Pour la prochaine fois')],
    ));
    expect(find.text('Pour la prochaine fois'), findsOneWidget);
  });
}
