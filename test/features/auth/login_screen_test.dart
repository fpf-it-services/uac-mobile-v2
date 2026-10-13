import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/features/auth/screens/login_screen.dart';

import '../../helpers/pump.dart';

Widget _screen() => wrapRouted(
      const LoginScreen(),
      extraRoutes: [
        GoRoute(path: '/public', builder: (_, _) => const Text('ÉCRAN PUBLIC')),
        GoRoute(path: '/forgot-password',
            builder: (_, _) => const Text('MOT DE PASSE OUBLIÉ')),
      ],
    );

Finder _emailField() => find.ancestor(
      of: find.text('Adresse email'),
      matching: find.byType(TextFormField),
    );

void main() {
  group('Affichage', () {
    testWidgets('affiche le titre et le sous-titre', (tester) async {
      await tester.pumpWidget(_screen());
      expect(find.text('UAC PartnerHub'), findsOneWidget);
      expect(find.text('Connectez-vous à votre espace'), findsOneWidget);
    });

    testWidgets('affiche les deux champs du formulaire', (tester) async {
      await tester.pumpWidget(_screen());
      expect(find.text('Adresse email'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
    });

    testWidgets('suggère le format d\'adresse UAC', (tester) async {
      await tester.pumpWidget(_screen());
      expect(find.text('prenom.nom@uac.bj'), findsOneWidget);
    });
  });

  group('Validation du formulaire', () {
    testWidgets('signale les champs vides à la soumission', (tester) async {
      await tester.pumpWidget(_screen());
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(find.text('L\'email est requis.'), findsOneWidget);
      expect(find.text('Le mot de passe est requis.'), findsOneWidget);
    });

    testWidgets('signale un email malformé', (tester) async {
      await tester.pumpWidget(_screen());
      await tester.enterText(_emailField(), 'pas-un-email');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(find.text('Email invalide.'), findsOneWidget);
    });

    testWidgets('n\'exige pas de mot de passe complexe à la connexion',
        (tester) async {
      // La rigueur est appliquée côté serveur : un ancien mot de passe simple
      // doit pouvoir être saisi sans blocage local.
      await tester.pumpWidget(_screen());
      await tester.enterText(_emailField(), 'jean@uac.bj');
      await tester.enterText(find.byType(TextFormField).last, 'simple');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(find.text('Au moins une majuscule.'), findsNothing);
      expect(find.text('Au moins 6 caractères.'), findsNothing);
    });

    testWidgets('un email valide ne déclenche pas d\'erreur de format',
        (tester) async {
      await tester.pumpWidget(_screen());
      await tester.enterText(_emailField(), 'jean@uac.bj');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(find.text('Email invalide.'), findsNothing);
    });
  });

  group('Champ mot de passe', () {
    testWidgets('est masqué par défaut', (tester) async {
      await tester.pumpWidget(_screen());
      final field = tester.widget<TextField>(find.byType(TextField).last);
      expect(field.obscureText, isTrue);
    });

    testWidgets('peut être révélé puis masqué à nouveau', (tester) async {
      await tester.pumpWidget(_screen());

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField).last).obscureText,
        isFalse,
      );

      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField).last).obscureText,
        isTrue,
      );
    });
  });

  group('Navigation', () {
    testWidgets('la flèche retour renvoie vers l\'espace public', (tester) async {
      await tester.pumpWidget(_screen());
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.text('ÉCRAN PUBLIC'), findsOneWidget);
    });
  });

  group('Mise en page', () {
    testWidgets('ne déborde pas sur un petit écran', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_screen());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('reste utilisable en largeur desktop', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_screen());
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  });
}
