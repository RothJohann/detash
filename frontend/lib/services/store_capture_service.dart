import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

/// Captures d'écran pour la fiche Play Store (S106, UI-20261128-194).
///
/// Le Store veut un PNG 24 bits sans transparence, de 320 à 3840 px, dont le
/// grand côté ne dépasse pas deux fois le petit. Un téléphone récent (20:9) est
/// plus allongé : la capture est complétée sur les côtés par la couleur de fond,
/// sans rien couper de l'écran.
const int capturePixelsMax = 3840;

Uint8List normaliserCapture(
  Uint8List rgba,
  int largeur,
  int hauteur, {
  required int fondArgb,
  int rognerHaut = 0,
  int rognerBas = 0,
}) {
  var source = img.Image.fromBytes(
    width: largeur,
    height: hauteur,
    bytes: rgba.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  // Zones de la barre d'état et de la barre de gestes, vides dans la capture :
  // les retirer suffit souvent à revenir au ratio 2:1 sans bandes sur les côtés
  // (captures de detash du 2026-11-29).
  final haut = rognerHaut.clamp(0, hauteur ~/ 4);
  final bas = rognerBas.clamp(0, hauteur ~/ 4);
  if (haut + bas > 0) {
    source = img.copyCrop(source,
        x: 0, y: haut, width: largeur, height: hauteur - haut - bas);
    hauteur = source.height;
  }
  var w = largeur;
  var h = hauteur;
  if (h > 2 * w) {
    w = (h / 2).ceil();
  } else if (w > 2 * h) {
    h = (w / 2).ceil();
  }
  final fond = img.ColorRgb8(
    (fondArgb >> 16) & 0xff,
    (fondArgb >> 8) & 0xff,
    fondArgb & 0xff,
  );
  var toile = img.Image(width: w, height: h, numChannels: 3);
  img.fill(toile, color: fond);
  img.compositeImage(
    toile,
    source,
    dstX: (w - largeur) ~/ 2,
    dstY: (h - hauteur) ~/ 2,
  );
  final plusGrand = math.max(w, h);
  if (plusGrand > capturePixelsMax) {
    final echelle = capturePixelsMax / plusGrand;
    toile = img.copyResize(
      toile,
      width: (w * echelle).round(),
      height: (h * echelle).round(),
      interpolation: img.Interpolation.average,
    );
  }
  return img.encodePng(toile);
}

class StoreCaptureService {
  StoreCaptureService({required this.appgenBackendUrl, http.Client? client})
      : _client = client ?? http.Client();

  final String appgenBackendUrl;
  final http.Client _client;

  /// Envoie la capture à APPGEN, qui la range dans `store/captures/` du projet.
  /// Rend le nombre de captures du projet.
  Future<int> envoyer(Uint8List png, {required String genappSlug}) async {
    final base = appgenBackendUrl.replaceFirst(RegExp(r'/$'), '');
    final uri = Uri.parse(
      '$base/genapps/template/projects/${Uri.encodeComponent(genappSlug)}/store-captures',
    );
    final response = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'dataBase64': base64Encode(png)}),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      var message = 'Erreur APPGEN ${response.statusCode}';
      try {
        final detail = (jsonDecode(response.body) as Map)['detail'];
        if (detail != null) {
          message = detail.toString();
        }
      } catch (_) {
        // message par défaut
      }
      throw StateError(message);
    }
    final parsed = jsonDecode(response.body);
    return parsed is Map && parsed['count'] is num
        ? (parsed['count'] as num).toInt()
        : 0;
  }
}
