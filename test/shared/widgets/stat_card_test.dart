import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/shared/widgets/stat_card.dart';

import '../../helpers/pump.dart';

void main() {
  group('StatCard', () {
    testWidgets('affiche valeur, libellé et icône', (tester) async {
      await tester.pumpWidget(wrap(const StatCard(
        label: 'Partenariats',
        value: '42',
        icon: Icons.handshake,
      )));
      expect(find.text('42'), findsOneWidget);
      expect(find.text('Partenariats'), findsOneWidget);
      expect(find.byIcon(Icons.handshake), findsOneWidget);
    });

    testWidgets('masque le sous-titre quand il est absent', (tester) async {
      await tester.pumpWidget(wrap(const StatCard(
        label: 'Projets', value: '7', icon: Icons.work,
      )));
      expect(find.text('Projets'), findsOneWidget);
      expect(find.byType(Text), findsNWidgets(2)); // valeur + libellé
    });

    testWidgets('affiche le sous-titre quand il est fourni', (tester) async {
      await tester.pumpWidget(wrap(const StatCard(
        label: 'Projets', value: '7', icon: Icons.work, subtitle: '+2 ce mois',
      )));
      expect(find.text('+2 ce mois'), findsOneWidget);
    });

    testWidgets('déclenche onTap', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(wrap(StatCard(
        label: 'Accords', value: '12', icon: Icons.description,
        onTap: () => tapped++,
      )));
      await tester.tap(find.byType(StatCard));
      expect(tapped, 1);
    });

    testWidgets('reste inerte sans onTap', (tester) async {
      await tester.pumpWidget(wrap(const StatCard(
        label: 'Accords', value: '12', icon: Icons.description,
      )));
      await tester.tap(find.byType(StatCard));
      expect(tester.takeException(), isNull);
    });

    testWidgets('applique la couleur à l\'icône', (tester) async {
      await tester.pumpWidget(wrap(const StatCard(
        label: 'X', value: '1', icon: Icons.star, color: Colors.purple,
      )));
      expect(tester.widget<Icon>(find.byIcon(Icons.star)).color, Colors.purple);
    });

    group('robustesse d\'affichage', () {
      testWidgets('une valeur très longue ne déborde pas sur petit écran', (tester) async {
        await tester.pumpWidget(wrap(
          const SizedBox(
            width: 120,
            child: StatCard(
              label: 'Budget total consolidé',
              value: '1 234 567 890',
              icon: Icons.euro,
            ),
          ),
          size: TestSizes.phone,
        ));
        // FittedBox + ellipsis doivent absorber le dépassement.
        expect(tester.takeException(), isNull);
      });

      testWidgets('un libellé long est tronqué sur une ligne', (tester) async {
        await tester.pumpWidget(wrap(const StatCard(
          label: 'Un libellé beaucoup trop long pour tenir sur cette carte',
          value: '3',
          icon: Icons.info,
        )));
        final label = tester.widget<Text>(
          find.text('Un libellé beaucoup trop long pour tenir sur cette carte'),
        );
        expect(label.maxLines, 1);
        expect(label.overflow, TextOverflow.ellipsis);
      });
    });
  });
}
