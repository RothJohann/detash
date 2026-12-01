import 'package:appgen_graph_runtime/appgen_graph_runtime.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Audit S175 (2026-11-29) : retour arrière, avancement, marqueurs d'image et
/// présentation « GENAPP » du parcours.
Map<String, dynamic> _graphe() => {
      'id': 'g',
      'start_node': 'q_tissu',
      'nodes': [
        {
          'id': 'q_tissu',
          'type': 'question',
          'prompt': 'Quel tissu ?',
          'input_key': 'tissu',
          'input_type': 'choice',
          'choices': [
            {'value': 'coton', 'label': 'Coton'},
            {'value': 'laine', 'label': 'Laine'},
          ],
          'next': {'coton': 'r_tissu', 'laine': 'r_tissu'},
        },
        {
          'id': 'r_tissu',
          'type': 'router',
          'routes': [
            {
              'when': {
                '==': [
                  {'var': 'tissu'},
                  'laine',
                ],
              },
              'next': 'a_laine',
            },
          ],
          'default_next': 'a_coton',
        },
        {
          'id': 'a_coton',
          'type': 'action',
          'title': 'Matériel : coton',
          'message': 'Rince à froid. [image : rinçage par l’envers]',
          'next': 'a_suite',
        },
        {
          'id': 'a_laine',
          'type': 'action',
          'title': 'Laine',
          'message': 'Doucement.',
          'next': 'a_suite',
        },
        {
          'id': 'a_suite',
          'type': 'action',
          'title': 'Suite',
          'message': 'M',
          'next': 'fin',
        },
        {'id': 'fin', 'type': 'end', 'title': 'Fin', 'summary': 'S'},
      ],
    };

void main() {
  group('GraphEngine.back (SIG-20261129123655)', () {
    test('saute le router de l’historique et revient à la question', () {
      final engine = GraphEngine(_graphe());
      final etat = engine.answer(engine.start(), 'coton');
      expect(etat.currentNodeId, 'a_coton');
      expect(etat.history, ['q_tissu', 'r_tissu']);

      // L'ancien retour (un pas) visait r_tissu, qui ramenait à a_coton.
      final retour = engine.back(etat);
      expect(retour.currentNodeId, 'q_tissu');
      expect(retour.history, isEmpty);
      expect(engine.canGoBack(etat), isTrue);
    });

    test('à la première étape, pas de retour', () {
      final engine = GraphEngine(_graphe());
      final etat = engine.start();
      expect(engine.canGoBack(etat), isFalse);
      expect(engine.back(etat).currentNodeId, 'q_tissu');
    });
  });

  test('avancement : étapes montrées sur le plus court chemin restant', () {
    final engine = GraphEngine(_graphe());
    final debut = engine.start();
    expect(engine.avancement(debut), 0);
    final apres = engine.answer(debut, 'coton'); // 1 faite, 2 restantes
    expect(engine.avancement(apres), closeTo(1 / 3, 0.001));
    final fin = engine.answer(engine.answer(apres), null);
    expect(engine.avancement(fin), 1);
  });

  test('les marqueurs [image : …] ne s’affichent pas', () {
    expect(
        sansMarqueursImage('Rince. [image : rinçage par l’envers]'), 'Rince.');
    expect(sansMarqueursImage('[Image: test] Tamponne.'), 'Tamponne.');
    expect(sansMarqueursImage('Rien à retirer [1].'), 'Rien à retirer [1].');
  });

  group('présentation', () {
    GraphRuntimePayload payload({List<String> history = const []}) =>
        GraphRuntimePayload(
          graphId: 'g',
          isFinished: false,
          state: GraphRuntimeState(
            graphId: 'g',
            currentNodeId: 'a_coton',
            answers: <String, dynamic>{},
            history: history,
            isFinished: false,
            lastTransitionReason: null,
          ),
          currentNode: (_graphe()['nodes'] as List)[2] as Map<String, dynamic>,
        );

    Future<int> monter(
      WidgetTester tester, {
      required GraphWorkflowPresentation presentation,
      required bool canGoBack,
    }) async {
      var retours = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: GraphWorkflowView(
            payload: payload(history: const ['q_tissu', 'r_tissu']),
            graphTitle: 'Detash',
            graphDescription: '',
            projectId: 'p',
            backendUrl: '',
            progress: 0.4,
            loading: false,
            onAnswer: (_) async {},
            onBack: () async => retours++,
            onRestart: () async {},
            labelById: (id) => id,
            presentation: presentation,
            canGoBack: canGoBack,
          ),
        ),
      ));
      if (canGoBack && presentation == GraphWorkflowPresentation.genapp) {
        await tester.tap(find.byKey(const Key('etape-precedente')));
      }
      return retours;
    }

    testWidgets('GENAPP : ni en-tête, ni fil, ni type ; retour en haut',
        (tester) async {
      final retours = await monter(tester,
          presentation: GraphWorkflowPresentation.genapp, canGoBack: true);
      expect(retours, 1);
      expect(find.byKey(const Key('barre-avancement')), findsOneWidget);
      expect(find.textContaining('Statut'), findsNothing);
      expect(find.byType(ActionChip), findsNothing);
      expect(find.text('Action'), findsNothing);
      expect(find.text('Retour étape'), findsNothing);
      expect(find.text('Rince à froid.'), findsOneWidget);
      expect(find.textContaining('[image'), findsNothing);
    });

    testWidgets('GENAPP : pas de lien de retour à la première étape',
        (tester) async {
      await monter(tester,
          presentation: GraphWorkflowPresentation.genapp, canGoBack: false);
      expect(find.byKey(const Key('etape-precedente')), findsNothing);
    });

    testWidgets('atelier : en-tête et fil gardés, retour masqué si impossible',
        (tester) async {
      await monter(tester,
          presentation: GraphWorkflowPresentation.atelier, canGoBack: false);
      expect(find.textContaining('Statut'), findsOneWidget);
      expect(find.text('Action'), findsOneWidget);
      expect(find.text('Retour étape'), findsNothing);
    });
  });
}
