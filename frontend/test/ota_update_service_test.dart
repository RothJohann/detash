import 'package:flutter_test/flutter_test.dart';
import 'package:genapp_template_frontend/services/ota_update_service.dart';

// 2026-11-23 (SIG-20261123073802) : l'OTA de la GENAPP passe par APPGEN, et un
// apkUrl relatif (« /download/latest.apk ») ne s'ouvrait pas.
void main() {
  test('adresse OTA servie par APPGEN', () {
    expect(
      otaBaseUrlViaAppgen('http://192.0.2.10:8000/', 'detash'),
      'http://192.0.2.10:8000/genapps/template/projects/detash',
    );
  });

  test('apkUrl relatif résolu contre le serveur OTA', () {
    const base = 'http://192.0.2.10:8000/genapps/template/projects/detash';
    expect(
      resolveApkUrl(
              base, '/genapps/template/projects/detash/download/latest.apk')
          .toString(),
      'http://192.0.2.10:8000/genapps/template/projects/detash/download/latest.apk',
    );
    expect(resolveApkUrl(base, 'https://ex.org/a.apk').toString(),
        'https://ex.org/a.apk');
    expect(resolveApkUrl(base, ''), isNull);
  });

  // SIG-20261129173308 : la version installée face à la version publiée.
  test('diagnostic OTA selon la version installée', () {
    const publiee = OtaPublishedVersion(
        versionCode: 14, versionName: '0.5.4', apkUrl: '/a.apk');
    String diag(int build) => diagnosticOta(
        versionInstallee: '0.5.x+$build',
        buildInstalle: build,
        publiee: publiee);
    expect(
        diag(13), 'Mise à jour disponible : 0.5.4+14 (installée : 0.5.x+13).');
    expect(diag(14), 'Tu as déjà la dernière version.');
    expect(diag(15), contains('plus récente'));
    expect(diag(0), contains('inconnue'));
  });
}
