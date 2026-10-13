/// Écran de démarrage.
///
/// Régression couverte : l'app restait bloquée au démarrage, sans jamais
/// marquer le splash comme terminé — le routeur ne redirigeait donc jamais.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/features/splash/providers/splash_provider.dart';
import 'package:uac_app/features/splash/screens/splash_screen.dart';

import '../../helpers/pump.dart';

/// Le splash attend 3 s avant de se marquer terminé : sans avancer le temps,
/// le test se termine avec un timer encore actif.
Future<void> _drainSplashTimer(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

void main() {
  group('Affichage', () {
    testWidgets('affiche le nom et la baseline de l\'application',
        (tester) async {
      await tester.pumpWidget(wrap(const SplashScreen()));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('UAC PartnerHub'), findsOneWidget);
      expect(find.text('Plateforme de Collaboration Universitaire'), findsOneWidget);
      expect(find.text('Chargement...'), findsOneWidget);

      await _drainSplashTimer(tester);
    });

    testWidgets('utilise le fond de marque, pas un écran blanc', (tester) async {
      await tester.pumpWidget(wrap(const SplashScreen()));
      await tester.pump();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
      expect(scaffold.backgroundColor, AppColors.primary);

      await _drainSplashTimer(tester);
    });

    testWidgets('affiche le logo', (tester) async {
      await tester.pumpWidget(wrap(const SplashScreen()));
      await tester.pump();
      expect(find.byType(Image), findsOneWidget);
      await _drainSplashTimer(tester);
    });
  });

  group('Fin du splash', () {
    testWidgets('ne se termine pas immédiatement', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SplashScreen()),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(container.read(splashCompleteProvider), isFalse);
      await _drainSplashTimer(tester);
    });

    testWidgets('se termine après le délai et débloque la navigation',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SplashScreen()),
        ),
      );

      await tester.pump(const Duration(seconds: 4));
      expect(container.read(splashCompleteProvider), isTrue,
          reason: 'sans ce passage à true, l\'app reste bloquée au démarrage');

      await _drainSplashTimer(tester);
    });
  });

  group('Mise en page', () {
    testWidgets('ne déborde pas sur un petit écran', (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrap(const SplashScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);

      await _drainSplashTimer(tester);
    });
  });
}
