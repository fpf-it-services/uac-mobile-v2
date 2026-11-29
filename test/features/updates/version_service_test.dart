/// Décision de mise à jour.
///
/// Régression couverte : une boucle de mise à jour infinie en production, due à
/// un `version_code` serveur supérieur à celui de l'installeur réellement
/// distribué — l'app redemandait la mise à jour à chaque lancement.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uac_app/features/updates/data/version_service.dart';

/// Build installé simulé pour toute la suite.
const _installedBuild = '3';

/// `PackageInfo.fromPlatform()` met son résultat en cache statique : passer par
/// `setMockInitialValues` est le seul moyen de changer le build entre deux tests.
void _mockPackageInfo({String buildNumber = _installedBuild}) {
  TestWidgetsFlutterBinding.ensureInitialized();
  PackageInfo.setMockInitialValues(
    appName: 'UAC PartnerHub',
    packageName: 'bj.uac.partnerhub',
    version: '2.0.0',
    buildNumber: buildNumber,
    buildSignature: '',
  );
}

/// Clé de plateforme que le service interroge. Le service s'appuie sur
/// `defaultTargetPlatform` (et non `dart:io`, indisponible sur le Web) : sous
/// `flutter test` il vaut « android » quelle que soit la machine hôte.
String get _platformKey => switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.windows => 'windows',
      TargetPlatform.linux => 'linux',
      _ => 'unsupported',
    };

http.Client _clientReturning(
  Map<String, dynamic> body, {
  int status = 200,
}) =>
    MockClient((_) async => http.Response(
          jsonEncode(body),
          status,
          headers: {'content-type': 'application/json'},
        ));

Map<String, dynamic> _payload({
  required int versionCode,
  String version = '2.0.1',
  String releaseNotes = 'Notes',
  bool forceUpdate = false,
  String url = 'http://example.test/download/',
}) =>
    {
      _platformKey: {
        'version': version,
        'version_code': versionCode,
        'release_notes': releaseNotes,
        'force_update': forceUpdate,
        'url': url,
      },
    };

void main() {
  setUp(_mockPackageInfo);

  group('Décision de mise à jour', () {
    test('aucune mise à jour quand le serveur est à la même version', () async {
      final service = VersionService(client: _clientReturning(_payload(versionCode: 3)));
      expect(await service.checkForUpdate(), isNull);
    });

    test('aucune mise à jour quand le serveur est en retard', () async {
      // Exactement le scénario de la boucle infinie, côté sain.
      final service = VersionService(client: _clientReturning(_payload(versionCode: 2)));
      expect(await service.checkForUpdate(), isNull);
    });

    test('mise à jour proposée quand le serveur est en avance', () async {
      final service = VersionService(client: _clientReturning(_payload(versionCode: 4)));
      final update = await service.checkForUpdate();
      expect(update, isNotNull);
      expect(update!.versionCode, 4);
    });

    test('un écart de plusieurs versions est détecté', () async {
      final service = VersionService(client: _clientReturning(_payload(versionCode: 99)));
      expect((await service.checkForUpdate())!.versionCode, 99);
    });
  });

  group('Contenu de la mise à jour', () {
    test('reprend version, notes et URL du serveur', () async {
      final service = VersionService(
        client: _clientReturning(_payload(
          versionCode: 5,
          version: '2.1.0',
          releaseNotes: 'Correctif du splash',
          url: 'http://example.test/apk/',
        )),
      );
      final update = (await service.checkForUpdate())!;
      expect(update.version, '2.1.0');
      expect(update.releaseNotes, 'Correctif du splash');
      expect(update.downloadUrl, 'http://example.test/apk/');
    });

    test('remonte le caractère obligatoire', () async {
      final forced = VersionService(
        client: _clientReturning(_payload(versionCode: 5, forceUpdate: true)),
      );
      expect((await forced.checkForUpdate())!.isForced, isTrue);

      final optional = VersionService(
        client: _clientReturning(_payload(versionCode: 5, forceUpdate: false)),
      );
      expect((await optional.checkForUpdate())!.isForced, isFalse);
    });

    test('valeurs par défaut quand des champs manquent', () async {
      final service = VersionService(
        client: _clientReturning({
          _platformKey: {'version_code': 5},
        }),
      );
      final update = (await service.checkForUpdate())!;
      expect(update.version, '1.0.0');
      expect(update.releaseNotes, '');
      expect(update.isForced, isFalse);
      expect(update.downloadUrl, '');
    });
  });

  group('Robustesse', () {
    test('une réponse non-200 n\'annonce pas de mise à jour', () async {
      final service = VersionService(
        client: _clientReturning(_payload(versionCode: 9), status: 500),
      );
      expect(await service.checkForUpdate(), isNull);
    });

    test('une plateforme absente de la réponse n\'annonce rien', () async {
      final service = VersionService(
        client: _clientReturning({'plateforme_inconnue': {'version_code': 9}}),
      );
      expect(await service.checkForUpdate(), isNull);
    });

    test('version_code manquant est traité comme 1', () async {
      final service = VersionService(
        client: _clientReturning({
          _platformKey: {'version': '2.0.0'},
        }),
      );
      // 1 <= build installé (3) -> pas de mise à jour.
      expect(await service.checkForUpdate(), isNull);
    });

    test('un buildNumber illisible retombe sur 1', () async {
      _mockPackageInfo(buildNumber: 'pas-un-nombre');
      final service = VersionService(client: _clientReturning(_payload(versionCode: 2)));
      // Build courant = 1, serveur = 2 -> mise à jour attendue.
      expect(await service.checkForUpdate(), isNotNull);
    });
  });
}
