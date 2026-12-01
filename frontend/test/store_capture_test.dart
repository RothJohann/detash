import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:genapp_template_frontend/screens/app_shell_screen.dart';
import 'package:genapp_template_frontend/services/store_capture_service.dart';

class _FauxEnvoi extends StoreCaptureService {
  _FauxEnvoi() : super(appgenBackendUrl: 'http://127.0.0.1:9');

  final List<Uint8List> recues = <Uint8List>[];

  @override
  Future<int> envoyer(Uint8List png, {required String genappSlug}) async {
    recues.add(png);
    return recues.length + 2;
  }
}

Uint8List _rgba(int largeur, int hauteur, List<int> couleur) {
  final octets = Uint8List(largeur * hauteur * 4);
  for (var i = 0; i < octets.length; i += 4) {
    octets.setRange(i, i + 4, couleur);
  }
  return octets;
}

void main() {
  test('capture 20:9 complétée sur les côtés : ratio 2:1 au plus, sans alpha',
      () {
    final png = normaliserCapture(
      _rgba(108, 240, [200, 30, 30, 255]),
      108,
      240,
      fondArgb: 0xFFFFFFFF,
    );
    final image = img.decodePng(png)!;
    expect((image.width, image.height), (120, 240));
    expect(image.numChannels, 3);
    expect(image.getPixel(2, 120).r, 255); // bande ajoutée : fond blanc
    expect(image.getPixel(2, 120).g, 255);
    expect(image.getPixel(60, 120).g, 30); // écran intact au centre
  });

  test('barres système retirées : le ratio revient à 2:1 sans bandes', () {
    // Écran 20:9 (126 × 277) : 10 px de barre d'état, 20 px de barre de gestes.
    final png = normaliserCapture(
      _rgba(126, 277, [200, 30, 30, 255]),
      126,
      277,
      fondArgb: 0xFFFFFFFF,
      rognerHaut: 10,
      rognerBas: 20,
    );
    final image = img.decodePng(png)!;
    expect((image.width, image.height), (126, 247));
    expect(image.getPixel(1, 120).g, 30); // aucune bande ajoutée
  });

  test('capture déjà au bon ratio : inchangée, transparence aplatie', () {
    final png = normaliserCapture(
      _rgba(100, 180, [0, 0, 0, 0]),
      100,
      180,
      fondArgb: 0xFF102030,
    );
    final image = img.decodePng(png)!;
    expect((image.width, image.height), (100, 180));
    expect(image.getPixel(50, 90).b, 0x30);
  });

  test('capture trop grande ramenée à 3840 px au plus', () {
    final png = normaliserCapture(
      _rgba(2000, 4000, [10, 10, 10, 255]),
      2000,
      4000,
      fondArgb: 0xFFFFFFFF,
    );
    final image = img.decodePng(png)!;
    expect((image.width, image.height), (1920, 3840));
  });

  testWidgets('le mode capture montre la vue publiée et envoie l\'écran',
      (tester) async {
    final envoi = _FauxEnvoi();
    await tester.pumpWidget(
      MaterialApp(home: AppShellScreen(storeCaptureService: envoi)),
    );
    expect(find.text('Admin'), findsOneWidget);

    await tester.tap(find.byTooltip('Captures pour le Store'));
    await tester.pumpAndSettle();

    // Vue de l'app publiée : ni Admin, ni Signaler, ni l'appareil photo.
    expect(find.text('Admin'), findsNothing);
    expect(find.byIcon(Icons.bug_report_outlined), findsNothing);
    expect(find.byTooltip('Captures pour le Store'), findsNothing);
    expect(find.byKey(const Key('panneau-capture')), findsOneWidget);
    expect(find.text('Aucune capture envoyée'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Capturer'));
      for (var i = 0; i < 50 && envoi.recues.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await tester.pumpAndSettle();
    expect(envoi.recues, hasLength(1));
    final capture = img.decodePng(envoi.recues.single)!;
    expect(capture.numChannels, 3);
    expect(find.text('1 envoyée (3 au total)'), findsOneWidget);

    await tester.tap(find.text('Terminer'));
    await tester.pumpAndSettle();
    expect(find.text('Admin'), findsOneWidget);
    expect(find.byKey(const Key('panneau-capture')), findsNothing);
  });
}
