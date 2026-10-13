/// Écran liste des partenariats — états chargement, erreur, vide, données.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/features/partnerships/data/partnership_service.dart';
import 'package:uac_app/features/partnerships/models/partnership.dart';
import 'package:uac_app/features/partnerships/providers/partnership_provider.dart';
import 'package:uac_app/features/partnerships/screens/partnerships_screen.dart';
import 'package:uac_app/shared/models/pagination.dart';
import 'package:uac_app/shared/widgets/app_error.dart';

import '../../helpers/auth.dart';
import '../../helpers/pump.dart';

class _MockPartnershipService extends Mock implements PartnershipService {}

Partnership _partnership(String title) => Partnership.fromJson({
      'id': title.hashCode.abs(),
      'name': title,
      'status': 'actif',
      'cooperation_type': 'international',
      'start_date': '2026-01-01',
    });

PaginatedResponse<Partnership> _page(List<Partnership> items) =>
    PaginatedResponse(count: items.length, results: items);

void main() {
  late _MockPartnershipService service;

  setUp(() {
    service = _MockPartnershipService();
    when(() => service.getStats()).thenAnswer((_) async => throw
        const NetworkException());
  });

  /// Monte l'écran en largeur téléphone (le desktop a sa propre mise en page).
  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrapRouted(
      const PartnershipsScreen(),
      overrides: [
        authenticatedAs('super_admin'),
        partnershipServiceProvider.overrideWithValue(service),
      ],
    ));
  }

  group('État de chargement', () {
    testWidgets('affiche un indicateur pendant la requête', (tester) async {
      final pending = Completer<PaginatedResponse<Partnership>>();
      when(() => service.getPartnerships(
            page: any(named: 'page'),
            status: any(named: 'status'),
            cooperationScope: any(named: 'cooperationScope'),
            search: any(named: 'search'),
          )).thenAnswer((_) => pending.future);

      await pumpScreen(tester);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsWidgets);

      pending.complete(_page([]));
      await tester.pumpAndSettle();
    });
  });

  group('État vide', () {
    testWidgets('affiche un message explicite', (tester) async {
      when(() => service.getPartnerships(
            page: any(named: 'page'),
            status: any(named: 'status'),
            cooperationScope: any(named: 'cooperationScope'),
            search: any(named: 'search'),
          )).thenAnswer((_) async => _page([]));

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.text('Aucun partenariat trouvé.'), findsOneWidget);
    });
  });

  group('État erreur', () {
    testWidgets('une panne réseau affiche un message dédié', (tester) async {
      when(() => service.getPartnerships(
            page: any(named: 'page'),
            status: any(named: 'status'),
            cooperationScope: any(named: 'cooperationScope'),
            search: any(named: 'search'),
          )).thenThrow(const NetworkException());

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.byType(AppError), findsOneWidget);
      expect(find.textContaining('Pas de connexion internet'), findsOneWidget);
    });

    testWidgets('un refus de permission affiche le bon message', (tester) async {
      when(() => service.getPartnerships(
            page: any(named: 'page'),
            status: any(named: 'status'),
            cooperationScope: any(named: 'cooperationScope'),
            search: any(named: 'search'),
          )).thenThrow(const PermissionException());

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.textContaining('n\'avez pas accès'), findsOneWidget);
    });

    testWidgets('propose de réessayer', (tester) async {
      when(() => service.getPartnerships(
            page: any(named: 'page'),
            status: any(named: 'status'),
            cooperationScope: any(named: 'cooperationScope'),
            search: any(named: 'search'),
          )).thenThrow(const NetworkException());

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets('le bouton Réessayer relance la requête', (tester) async {
      var calls = 0;
      when(() => service.getPartnerships(
            page: any(named: 'page'),
            status: any(named: 'status'),
            cooperationScope: any(named: 'cooperationScope'),
            search: any(named: 'search'),
          )).thenAnswer((_) async {
        calls++;
        throw const NetworkException();
      });

      await pumpScreen(tester);
      await tester.pumpAndSettle();
      expect(calls, 1);

      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(calls, 2);
    });
  });

  group('État avec données', () {
    testWidgets('liste les partenariats reçus', (tester) async {
      when(() => service.getPartnerships(
            page: any(named: 'page'),
            status: any(named: 'status'),
            cooperationScope: any(named: 'cooperationScope'),
            search: any(named: 'search'),
          )).thenAnswer((_) async => _page([
            _partnership('Accord Lyon'),
            _partnership('Accord Dakar'),
          ]));

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.text('Accord Lyon'), findsOneWidget);
      expect(find.text('Accord Dakar'), findsOneWidget);
      expect(find.text('Aucun partenariat trouvé.'), findsNothing);
    });

    testWidgets('n\'affiche ni erreur ni indicateur une fois chargé',
        (tester) async {
      when(() => service.getPartnerships(
            page: any(named: 'page'),
            status: any(named: 'status'),
            cooperationScope: any(named: 'cooperationScope'),
            search: any(named: 'search'),
          )).thenAnswer((_) async => _page([_partnership('Accord Lyon')]));

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.byType(AppError), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('ne déborde pas sur un écran étroit', (tester) async {
      when(() => service.getPartnerships(
            page: any(named: 'page'),
            status: any(named: 'status'),
            cooperationScope: any(named: 'cooperationScope'),
            search: any(named: 'search'),
          )).thenAnswer((_) async => _page([
            _partnership('Un intitulé de partenariat particulièrement long'),
          ]));

      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(wrapRouted(
        const PartnershipsScreen(),
        overrides: [
          authenticatedAs('super_admin'),
          partnershipServiceProvider.overrideWithValue(service),
        ],
      ));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
