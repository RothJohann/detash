import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:genapp_template_frontend/services/genapp_signalement_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// 2026-11-29 : la GENAPP liste ses signalements comme APPGEN.
void main() {
  test('liste des signalements de la GENAPP, plus récents en premier',
      () async {
    late Uri appel;
    final client = MockClient((request) async {
      appel = request.url;
      return http.Response(
        jsonEncode({
          'items': [
            {
              'id': 'A',
              'status': 'fixed',
              'createdAt': '2026-11-28T10:00:00Z',
              'comment': 'ancien',
              'treatmentNote': 'corrigé'
            },
            {
              'id': 'B',
              'status': 'new',
              'createdAt': '2026-11-29T10:00:00Z',
              'comment': 'récent'
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = GenappSignalementService(
        appgenBackendUrl: 'http://192.0.2.10:8000/', client: client);
    final liste = await service.fetchSignalements('detash');
    expect(appel.path, '/appgen/signalements/tickets');
    expect(appel.queryParameters['genappSlug'], 'detash');
    expect(appel.queryParameters['status'], 'all');
    expect(liste.map((s) => s.id), ['B', 'A']);
    expect(liste.last.treatmentNote, 'corrigé');
  });

  test('statuts affichés en libellés', () {
    expect(libelleStatutSignalement('fixed'), 'Corrigé');
    expect(libelleStatutSignalement('in_progress'), 'En cours');
    expect(libelleStatutSignalement(''), 'Nouveau');
  });
}
