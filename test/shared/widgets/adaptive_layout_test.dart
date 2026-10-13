import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/shared/widgets/adaptive_layout.dart';

import '../../helpers/pump.dart';

void main() {
  group('AdaptiveLayout', () {
    Widget layout() => AdaptiveLayout(
          mobile: (_) => const Text('mobile'),
          desktop: (_) => const Text('desktop'),
        );

    testWidgets('rend la variante mobile sous le seuil desktop', (tester) async {
      await tester.pumpWidget(wrap(layout(), size: TestSizes.phone));
      expect(find.text('mobile'), findsOneWidget);
      expect(find.text('desktop'), findsNothing);
    });

    testWidgets('une tablette reste en variante mobile', (tester) async {
      // Breakpoints.desktop = 1200 : 800px est encore « mobile » pour ce layout.
      await tester.pumpWidget(wrap(layout(), size: TestSizes.tablet));
      expect(find.text('mobile'), findsOneWidget);
    });

    testWidgets('rend la variante desktop au-delà du seuil', (tester) async {
      await tester.pumpWidget(wrap(layout(), size: TestSizes.desktop));
      expect(find.text('desktop'), findsOneWidget);
      expect(find.text('mobile'), findsNothing);
    });

    testWidgets('exactement 1200px bascule en desktop', (tester) async {
      await tester.pumpWidget(wrap(layout(), size: const Size(1200, 800)));
      expect(find.text('desktop'), findsOneWidget);
    });

    testWidgets('1199px reste en mobile', (tester) async {
      await tester.pumpWidget(wrap(layout(), size: const Size(1199, 800)));
      expect(find.text('mobile'), findsOneWidget);
    });

    testWidgets('sans variante desktop, mobile sert à toutes les tailles', (tester) async {
      final fallback = AdaptiveLayout(mobile: (_) => const Text('unique'));
      await tester.pumpWidget(wrap(fallback, size: TestSizes.desktop));
      expect(find.text('unique'), findsOneWidget);
    });
  });
}
