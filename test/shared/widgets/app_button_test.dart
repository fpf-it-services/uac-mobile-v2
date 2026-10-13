import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/shared/widgets/app_button.dart';

import '../../helpers/pump.dart';

void main() {
  group('AppButton', () {
    testWidgets('affiche son libellé', (tester) async {
      await tester.pumpWidget(wrap(AppButton(label: 'Enregistrer', onPressed: () {})));
      expect(find.text('Enregistrer'), findsOneWidget);
    });

    testWidgets('déclenche onPressed au tap', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        wrap(AppButton(label: 'Valider', onPressed: () => tapped++)),
      );
      await tester.tap(find.byType(AppButton));
      expect(tapped, 1);
    });

    testWidgets('est désactivé quand onPressed est null', (tester) async {
      await tester.pumpWidget(wrap(const AppButton(label: 'Inactif', onPressed: null)));
      final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(button.onPressed, isNull);
    });

    group('état de chargement', () {
      testWidgets('remplace le libellé par un indicateur', (tester) async {
        await tester.pumpWidget(
          wrap(AppButton(label: 'Envoyer', onPressed: () {}, loading: true)),
        );
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Envoyer'), findsNothing);
      });

      testWidgets('neutralise le tap pendant le chargement', (tester) async {
        var tapped = 0;
        await tester.pumpWidget(
          wrap(AppButton(label: 'Envoyer', onPressed: () => tapped++, loading: true)),
        );
        await tester.tap(find.byType(AppButton));
        expect(tapped, 0, reason: 'un double envoi ne doit pas être possible');
      });

      testWidgets('neutralise aussi le tap en variante outlined', (tester) async {
        var tapped = 0;
        await tester.pumpWidget(wrap(AppButton(
          label: 'Envoyer',
          onPressed: () => tapped++,
          loading: true,
          outlined: true,
        )));
        await tester.tap(find.byType(AppButton));
        expect(tapped, 0);
      });
    });

    group('variantes', () {
      testWidgets('outlined rend un OutlinedButton', (tester) async {
        await tester.pumpWidget(
          wrap(AppButton(label: 'Annuler', onPressed: () {}, outlined: true)),
        );
        expect(find.byType(OutlinedButton), findsOneWidget);
        expect(find.byType(ElevatedButton), findsNothing);
      });

      testWidgets('par défaut rend un ElevatedButton', (tester) async {
        await tester.pumpWidget(wrap(AppButton(label: 'OK', onPressed: () {})));
        expect(find.byType(ElevatedButton), findsOneWidget);
      });

      testWidgets('destructive applique la couleur d\'alerte', (tester) async {
        await tester.pumpWidget(
          wrap(AppButton(label: 'Supprimer', onPressed: () {}, destructive: true)),
        );
        final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
        final bg = button.style?.backgroundColor?.resolve({});
        expect(bg, const Color(0xFFD21034));
      });

      testWidgets('affiche l\'icône quand elle est fournie', (tester) async {
        await tester.pumpWidget(wrap(
          AppButton(label: 'Ajouter', onPressed: () {}, icon: Icons.add),
        ));
        expect(find.byIcon(Icons.add), findsOneWidget);
        expect(find.text('Ajouter'), findsOneWidget);
      });

      testWidgets('small réduit la taille de l\'icône', (tester) async {
        await tester.pumpWidget(wrap(AppButton(
          label: 'Ajouter', onPressed: () {}, icon: Icons.add, small: true,
        )));
        expect(tester.widget<Icon>(find.byIcon(Icons.add)).size, 16);
      });

      testWidgets('taille normale : icône à 18', (tester) async {
        await tester.pumpWidget(wrap(
          AppButton(label: 'Ajouter', onPressed: () {}, icon: Icons.add),
        ));
        expect(tester.widget<Icon>(find.byIcon(Icons.add)).size, 18);
      });
    });
  });
}
