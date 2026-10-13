import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/core/theme/app_colors.dart';
import 'package:uac_app/shared/widgets/status_badge.dart';

import '../../helpers/pump.dart';

Color _bgOf(WidgetTester tester) {
  final container = tester.widget<Container>(find.byType(Container));
  return (container.decoration! as BoxDecoration).color!;
}

void main() {
  group('StatusBadge — libellés', () {
    const cases = <String, String>{
      'actif': 'Actif',
      'active': 'Actif',
      'in_progress': 'En cours',
      'inactif': 'Inactif',
      'inactive': 'Inactif',
      'cancelled': 'Inactif',
      'completed': 'Terminé',
      'draft': 'Brouillon',
      'pending': 'En attente',
    };

    cases.forEach((status, label) {
      testWidgets('$status -> $label', (tester) async {
        await tester.pumpWidget(wrap(StatusBadge(status: status)));
        expect(find.text(label), findsOneWidget);
      });
    });

    testWidgets('un statut inconnu est affiché tel quel', (tester) async {
      await tester.pumpWidget(wrap(const StatusBadge(status: 'archive_2026')));
      expect(find.text('archive_2026'), findsOneWidget);
    });

    testWidgets('une chaîne vide ne fait pas planter le rendu', (tester) async {
      await tester.pumpWidget(wrap(const StatusBadge(status: '')));
      expect(find.byType(StatusBadge), findsOneWidget);
    });
  });

  group('StatusBadge — couleurs par famille de statut', () {
    testWidgets('actif et completed partagent la couleur « actif »', (tester) async {
      await tester.pumpWidget(wrap(const StatusBadge(status: 'actif')));
      expect(_bgOf(tester), AppColors.activeChip);

      await tester.pumpWidget(wrap(const StatusBadge(status: 'completed')));
      expect(_bgOf(tester), AppColors.activeChip);
    });

    testWidgets('inactif et cancelled partagent la couleur « inactif »', (tester) async {
      await tester.pumpWidget(wrap(const StatusBadge(status: 'inactif')));
      expect(_bgOf(tester), AppColors.inactiveChip);

      await tester.pumpWidget(wrap(const StatusBadge(status: 'cancelled')));
      expect(_bgOf(tester), AppColors.inactiveChip);
    });

    testWidgets('draft et pending partagent la couleur « en attente »', (tester) async {
      await tester.pumpWidget(wrap(const StatusBadge(status: 'draft')));
      expect(_bgOf(tester), AppColors.pendingChip);

      await tester.pumpWidget(wrap(const StatusBadge(status: 'pending')));
      expect(_bgOf(tester), AppColors.pendingChip);
    });

    testWidgets('un statut inconnu reste neutre', (tester) async {
      await tester.pumpWidget(wrap(const StatusBadge(status: 'inconnu')));
      expect(_bgOf(tester), AppColors.surfaceVariant);
    });
  });
}
