import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/shared/widgets/app_error.dart';

import '../../helpers/pump.dart';

void main() {
  group('AppError', () {
    testWidgets('affiche le message fourni', (tester) async {
      await tester.pumpWidget(wrap(const AppError(message: 'Oups')));
      expect(find.text('Oups'), findsOneWidget);
    });

    testWidgets('masque le bouton Réessayer sans callback', (tester) async {
      await tester.pumpWidget(wrap(const AppError(message: 'Oups')));
      expect(find.text('Réessayer'), findsNothing);
    });

    testWidgets('affiche et déclenche Réessayer', (tester) async {
      var retried = 0;
      await tester.pumpWidget(
        wrap(AppError(message: 'Oups', onRetry: () => retried++)),
      );
      expect(find.text('Réessayer'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      expect(retried, 1);
    });

    group('fromException — message adapté au type d\'erreur', () {
      testWidgets('réseau', (tester) async {
        await tester.pumpWidget(
          wrap(AppError.fromException(const NetworkException())),
        );
        expect(find.textContaining('Pas de connexion internet'), findsOneWidget);
        expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
      });

      testWidgets('timeout', (tester) async {
        await tester.pumpWidget(
          wrap(AppError.fromException(const TimeoutException())),
        );
        expect(find.textContaining('trop de temps'), findsOneWidget);
        expect(find.byIcon(Icons.timer_off_outlined), findsOneWidget);
      });

      testWidgets('session expirée', (tester) async {
        await tester.pumpWidget(
          wrap(AppError.fromException(const AuthException(message: 'x'))),
        );
        expect(find.textContaining('Session expirée'), findsOneWidget);
        expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      });

      testWidgets('permission refusée', (tester) async {
        await tester.pumpWidget(
          wrap(AppError.fromException(const PermissionException())),
        );
        expect(find.textContaining('n\'avez pas accès'), findsOneWidget);
        expect(find.byIcon(Icons.block_outlined), findsOneWidget);
      });

      testWidgets('404 a son propre message', (tester) async {
        await tester.pumpWidget(wrap(AppError.fromException(
          const ServerException(message: 'x', statusCode: 404),
        )));
        expect(find.text('Ressource introuvable.'), findsOneWidget);
        expect(find.byIcon(Icons.search_off_outlined), findsOneWidget);
      });

      testWidgets('500 affiche l\'erreur serveur générique', (tester) async {
        await tester.pumpWidget(wrap(AppError.fromException(
          const ServerException(message: 'x', statusCode: 500),
        )));
        expect(find.textContaining('Erreur serveur'), findsOneWidget);
        expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
      });

      testWidgets('validation remonte le message du serveur', (tester) async {
        await tester.pumpWidget(wrap(AppError.fromException(
          const ValidationException(message: 'Le titre est obligatoire'),
        )));
        expect(find.text('Le titre est obligatoire'), findsOneWidget);
      });

      testWidgets('exception inconnue tombe sur un message générique', (tester) async {
        await tester.pumpWidget(wrap(AppError.fromException(Exception('brut'))));
        expect(find.text('Une erreur inattendue est survenue.'), findsOneWidget);
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
      });

      testWidgets('null tombe sur un message générique', (tester) async {
        await tester.pumpWidget(wrap(AppError.fromException(null)));
        expect(find.text('Une erreur inattendue est survenue.'), findsOneWidget);
      });
    });

    testWidgets('l\'exception prime sur le message littéral', (tester) async {
      await tester.pumpWidget(wrap(const AppError(
        message: 'message ignoré',
        exception: NetworkException(),
      )));
      expect(find.text('message ignoré'), findsNothing);
      expect(find.textContaining('Pas de connexion internet'), findsOneWidget);
    });
  });

  group('AppLoading', () {
    testWidgets('affiche un indicateur seul par défaut', (tester) async {
      await tester.pumpWidget(wrap(const AppLoading()));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('affiche le message quand il est fourni', (tester) async {
      await tester.pumpWidget(wrap(const AppLoading(message: 'Chargement…')));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Chargement…'), findsOneWidget);
    });
  });

  group('AppEmpty', () {
    testWidgets('affiche le message et l\'icône par défaut', (tester) async {
      await tester.pumpWidget(wrap(const AppEmpty(message: 'Aucun partenariat')));
      expect(find.text('Aucun partenariat'), findsOneWidget);
      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    });

    testWidgets('accepte une icône personnalisée', (tester) async {
      await tester.pumpWidget(
        wrap(const AppEmpty(message: 'Vide', icon: Icons.folder_off)),
      );
      expect(find.byIcon(Icons.folder_off), findsOneWidget);
    });

    testWidgets('masque l\'action sans libellé', (tester) async {
      await tester.pumpWidget(
        wrap(AppEmpty(message: 'Vide', action: () {})),
      );
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('affiche et déclenche l\'action', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(wrap(AppEmpty(
        message: 'Vide',
        action: () => tapped++,
        actionLabel: 'Créer',
      )));
      await tester.tap(find.text('Créer'));
      expect(tapped, 1);
    });
  });
}
