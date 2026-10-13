/// Écran liste des projets — états chargement, erreur, vide, données.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/features/projects/data/project_service.dart';
import 'package:uac_app/features/projects/models/project.dart';
import 'package:uac_app/features/projects/providers/project_provider.dart';
import 'package:uac_app/features/projects/screens/projects_screen.dart';
import 'package:uac_app/shared/models/pagination.dart';
import 'package:uac_app/shared/widgets/app_error.dart';

import '../../helpers/auth.dart';
import '../../helpers/pump.dart';

class _MockProjectService extends Mock implements ProjectService {}

Project _project(String title) => Project.fromJson({
      'id': title.hashCode.abs(),
      'title': title,
      'status': 'in_progress',
      'start_date': '2026-01-01',
      'slug': title.toLowerCase().replaceAll(' ', '-'),
    });

PaginatedResponse<Project> _page(List<Project> items) =>
    PaginatedResponse(count: items.length, results: items);

void main() {
  late _MockProjectService service;

  void stubProjects(Future<PaginatedResponse<Project>> Function() answer) {
    when(() => service.getProjects(
          page: any(named: 'page'),
          status: any(named: 'status'),
          search: any(named: 'search'),
        )).thenAnswer((_) => answer());
  }

  setUp(() => service = _MockProjectService());

  Future<void> pumpScreen(WidgetTester tester, {Size size = const Size(400, 800)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrapRouted(
      const ProjectsScreen(),
      overrides: [
        authenticatedAs('porteur_projets'),
        projectServiceProvider.overrideWithValue(service),
      ],
    ));
  }

  group('État de chargement', () {
    testWidgets('affiche un indicateur pendant la requête', (tester) async {
      final pending = Completer<PaginatedResponse<Project>>();
      stubProjects(() => pending.future);

      await pumpScreen(tester);
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsWidgets);

      pending.complete(_page([]));
      await tester.pumpAndSettle();
    });
  });

  group('État vide', () {
    testWidgets('affiche un message explicite', (tester) async {
      stubProjects(() async => _page([]));

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.text('Aucun projet trouvé.'), findsOneWidget);
    });
  });

  group('État erreur', () {
    testWidgets('une panne réseau affiche un message dédié', (tester) async {
      stubProjects(() async => throw const NetworkException());

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.byType(AppError), findsOneWidget);
      expect(find.textContaining('Pas de connexion internet'), findsOneWidget);
    });

    testWidgets('une session expirée affiche le bon message', (tester) async {
      stubProjects(() async => throw const AuthException(message: 'x'));

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.textContaining('Session expirée'), findsOneWidget);
    });

    testWidgets('le bouton Réessayer relance la requête', (tester) async {
      var calls = 0;
      stubProjects(() async {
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
    testWidgets('liste les projets reçus', (tester) async {
      stubProjects(() async => _page([
            _project('Projet Alpha'),
            _project('Projet Beta'),
          ]));

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.text('Projet Alpha'), findsOneWidget);
      expect(find.text('Projet Beta'), findsOneWidget);
      expect(find.text('Aucun projet trouvé.'), findsNothing);
    });

    testWidgets('n\'affiche ni erreur ni indicateur une fois chargé',
        (tester) async {
      stubProjects(() async => _page([_project('Projet Alpha')]));

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(find.byType(AppError), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  group('Mise en page', () {
    testWidgets('ne déborde pas sur un écran étroit', (tester) async {
      stubProjects(() async => _page([
            _project('Un intitulé de projet particulièrement long à afficher'),
          ]));

      await pumpScreen(tester, size: const Size(320, 640));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('supporte une liste longue sans erreur', (tester) async {
      stubProjects(() async => _page([
            for (var i = 0; i < 20; i++) _project('Projet $i'),
          ]));

      await pumpScreen(tester);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Projet 0'), findsOneWidget);
    });
  });
}
