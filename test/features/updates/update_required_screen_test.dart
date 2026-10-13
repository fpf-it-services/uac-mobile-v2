/// Écran de mise à jour obligatoire.
///
/// Régressions couvertes ici :
///  - écran vide quand les infos de version n'étaient pas transmises ;
///  - bouton de téléchargement actif alors qu'aucune URL n'est disponible ;
///  - possibilité de sortir de l'écran par le bouton retour.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/features/updates/models/app_version.dart';
import 'package:uac_app/features/updates/providers/update_provider.dart';
import 'package:uac_app/features/updates/screens/update_required_screen.dart';

import '../../helpers/pump.dart';

const _update = AppVersionInfo(
  version: '2.0.0',
  versionCode: 4,
  releaseNotes: 'Correctif du splash au premier lancement',
  isForced: true,
  downloadUrl: 'http://example.test/download/apk/',
);

/// `PackageInfo.fromPlatform()` passe par un canal de plateforme absent en test.
void _mockPackageInfo() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/package_info'),
    (call) async => <String, dynamic>{
      'appName': 'UAC PartnerHub',
      'packageName': 'bj.uac.partnerhub',
      'version': '2.0.0',
      'buildNumber': '3',
    },
  );
}

Widget _screen({AppVersionInfo? pending}) => wrap(
      const UpdateRequiredScreen(),
      overrides: [
        pendingUpdateProvider.overrideWith((ref) => pending),
      ],
    );

void main() {
  setUp(_mockPackageInfo);

  group('Contenu', () {
    testWidgets('affiche le titre et la justification', (tester) async {
      await tester.pumpWidget(_screen(pending: _update));
      await tester.pump();
      expect(find.text('Mise à jour requise'), findsOneWidget);
      expect(find.textContaining('obligatoire'), findsOneWidget);
    });

    testWidgets('affiche la version cible issue du provider', (tester) async {
      await tester.pumpWidget(_screen(pending: _update));
      await tester.pump();
      expect(find.text('v2.0.0 (build 4)'), findsOneWidget);
    });

    testWidgets('affiche la version installée', (tester) async {
      await tester.pumpWidget(_screen(pending: _update));
      await tester.pumpAndSettle();
      expect(find.text('v2.0.0 (build 3)'), findsOneWidget);
    });

    testWidgets('affiche les notes de version', (tester) async {
      await tester.pumpWidget(_screen(pending: _update));
      await tester.pump();
      expect(find.text('Nouveautés'), findsOneWidget);
      expect(find.text('Correctif du splash au premier lancement'), findsOneWidget);
    });

    testWidgets('masque la section Nouveautés si les notes sont vides', (tester) async {
      await tester.pumpWidget(_screen(
        pending: const AppVersionInfo(
          version: '2.0.0', versionCode: 4, releaseNotes: '',
          isForced: true, downloadUrl: 'http://x.test/',
        ),
      ));
      await tester.pump();
      expect(find.text('Nouveautés'), findsNothing);
    });
  });

  group('Sans information de version (régression écran vide)', () {
    testWidgets('l\'écran reste lisible quand le provider est null', (tester) async {
      await tester.pumpWidget(_screen(pending: null));
      await tester.pump();
      // L'écran doit continuer d'expliquer la situation plutôt que rester blanc.
      expect(find.text('Mise à jour requise'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('le bouton de téléchargement est désactivé sans URL', (tester) async {
      await tester.pumpWidget(_screen(pending: null));
      await tester.pump();
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull,
          reason: 'sans URL, le bouton ne doit pas être cliquable');
    });
  });

  group('Actions', () {
    testWidgets('le bouton de téléchargement est actif avec une URL', (tester) async {
      await tester.pumpWidget(_screen(pending: _update));
      await tester.pump();
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNotNull);
    });

    testWidgets('propose de revérifier la mise à jour', (tester) async {
      await tester.pumpWidget(_screen(pending: _update));
      await tester.pump();
      expect(find.text('Revérifier'), findsOneWidget);
      final button = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
      expect(button.onPressed, isNotNull);
    });
  });

  group('Mise en page', () {
    testWidgets('le comparatif de versions ne déborde pas sur un écran étroit',
        (tester) async {
      // Régression : la ligne « version actuelle -> version requise » débordait
      // de 30px, ce qui tronquait les numéros de build sur les petits écrans.
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_screen(pending: _update));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('reste affichable sur un très petit écran', (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_screen(pending: _update));
      await tester.pumpAndSettle();
      expect(find.text('Mise à jour requise'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Sortie bloquée', () {
    testWidgets('le retour système est neutralisé', (tester) async {
      await tester.pumpWidget(_screen(pending: _update));
      await tester.pump();
      final popScope = tester.widget<PopScope>(find.byType(PopScope));
      expect(popScope.canPop, isFalse,
          reason: 'une mise à jour obligatoire ne doit pas être contournable');
    });
  });
}
