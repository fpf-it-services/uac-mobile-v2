/// Formulaire utilisateur — rôles proposés et validation des champs.
///
/// La liste des rôles proposés doit rester alignée sur ce que le backend
/// autorise (`_can_manage`) : proposer un rôle refusé côté serveur produit une
/// erreur incompréhensible pour l'utilisateur.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:uac_app/core/theme/app_theme.dart';
import 'package:uac_app/features/admin/providers/user_admin_provider.dart';
import 'package:uac_app/features/admin/screens/user_form_screen.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/models/user.dart';

import '../../helpers/auth.dart';

final _entities = [
  (name: 'Rectorat', slug: 'rectorat'),
  (name: 'FAST', slug: 'fast'),
];

Future<void> _pumpForm(
  WidgetTester tester, {
  required String connectedAs,
  AppUser? editing,
  bool isInternational = false,
}) async {
  tester.view.physicalSize = const Size(500, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  // `_roles` lit authProvider pendant le build sans le surveiller : si l'état
  // est encore en chargement au premier rendu, l'écran retombe sur la liste
  // par défaut. On résout donc l'authentification avant de monter l'écran.
  final container = ProviderContainer(overrides: [
    authenticatedAs(connectedAs),
    entitiesProvider.overrideWith((ref) async => _entities),
  ]);
  addTearDown(container.dispose);
  await container.read(authProvider.future);

  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: GoRouter(routes: [
        GoRoute(
          path: '/',
          builder: (_, _) =>
              UserFormScreen(user: editing, isInternational: isInternational),
        ),
      ]),
    ),
  ));
  await tester.pumpAndSettle();
}

/// Libellés proposés par la liste déroulante des rôles, telle que l'utilisateur
/// la voit une fois ouverte.
/// Il y a deux listes déroulantes (rôle et entité) : on vise celle du rôle.
Finder _roleDropdown() => find.ancestor(
      of: find.text('Rôle *'),
      matching: find.byType(DropdownButtonFormField<String>),
    );

/// Valeurs proposées par la liste déroulante des rôles.
///
/// `DropdownButtonFormField` n'expose pas ses items ; on lit ceux du
/// `DropdownButton` qu'il construit en interne.
Set<String> _offeredRoles(WidgetTester tester) {
  final button = tester.widget<DropdownButton<String>>(
    find.descendant(
      of: _roleDropdown(),
      matching: find.byType(DropdownButton<String>),
    ),
  );
  return button.items!.map((i) => i.value!).toSet();
}

/// Fait défiler jusqu'au bouton de soumission puis le presse.
Future<void> _submit(WidgetTester tester) async {
  final button = find.text("Créer l'utilisateur").first;
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Finder _fieldLabelled(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(TextFormField));

void main() {
  group('Rôles proposés selon le rôle connecté', () {
    testWidgets('super_admin peut créer les 7 rôles attribuables',
        (tester) async {
      await _pumpForm(tester, connectedAs: 'super_admin');
      expect(_offeredRoles(tester), {
        'super_admin', 'admin',
        'charge_cooperation_national', 'charge_cooperation_international',
        'charge_cooperation_entite', 'porteur_projets', 'partenaire_national',
      });
    });

    testWidgets('admin_national reste dans son périmètre', (tester) async {
      await _pumpForm(tester, connectedAs: 'admin_national');
      expect(_offeredRoles(tester), {
        'charge_cooperation_national', 'charge_cooperation_entite',
        'porteur_projets', 'partenaire_national',
      });
    });

    testWidgets('admin_international reste dans son périmètre', (tester) async {
      await _pumpForm(tester, connectedAs: 'admin_international');
      expect(_offeredRoles(tester), {
        'charge_cooperation_international', 'charge_cooperation_entite',
        'porteur_projets',
      });
    });

    testWidgets('charge national ne peut pas créer de chargé international',
        (tester) async {
      await _pumpForm(tester, connectedAs: 'charge_cooperation_national');
      final roles = _offeredRoles(tester);
      expect(roles, {
        'charge_cooperation_entite', 'porteur_projets', 'partenaire_national',
      });
      expect(roles.contains('charge_cooperation_international'), isFalse);
    });

    testWidgets('charge international ne peut pas créer de partenaire national',
        (tester) async {
      await _pumpForm(tester, connectedAs: 'charge_cooperation_international');
      final roles = _offeredRoles(tester);
      expect(roles, {'porteur_projets', 'charge_cooperation_entite'});
      expect(roles.contains('partenaire_national'), isFalse);
    });

    testWidgets('charge entité ne peut créer que des porteurs', (tester) async {
      await _pumpForm(tester, connectedAs: 'charge_cooperation_entite');
      expect(_offeredRoles(tester), {'porteur_projets'});
    });

    testWidgets('aucun rôle connecté ne peut proposer super_admin sauf les admins globaux',
        (tester) async {
      for (final role in [
        'admin_national',
        'admin_international',
        'charge_cooperation_national',
        'charge_cooperation_international',
        'charge_cooperation_entite',
      ]) {
        await _pumpForm(tester, connectedAs: role);
        expect(_offeredRoles(tester).contains('super_admin'), isFalse,
            reason: role);
      }
    });

    testWidgets('le contexte international restreint la liste', (tester) async {
      await _pumpForm(tester, connectedAs: 'super_admin', isInternational: true);
      expect(_offeredRoles(tester),
          {'porteur_projets', 'charge_cooperation_entite'});
    });
  });

  group('Validation de l\'email', () {
    testWidgets('l\'email est obligatoire', (tester) async {
      await _pumpForm(tester, connectedAs: 'super_admin');

      await _submit(tester);
      await tester.pumpAndSettle();

      expect(find.text('Email requis'), findsOneWidget);
    });

    testWidgets('un rôle interne exige une adresse @uac.bj', (tester) async {
      await _pumpForm(tester, connectedAs: 'super_admin');

      // Le rôle par défaut est porteur_projets (exempté) : on bascule.
      await tester.tap(_roleDropdown());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chargé Coopération Nationale').last);
      await tester.pumpAndSettle();

      await tester.enterText(_fieldLabelled('Email *'), 'externe@gmail.com');
      await _submit(tester);
      await tester.pumpAndSettle();

      expect(find.text('Ce rôle requiert une adresse @uac.bj'), findsOneWidget);
    });

    testWidgets('un porteur de projets accepte une adresse externe',
        (tester) async {
      await _pumpForm(tester, connectedAs: 'super_admin');

      await tester.enterText(_fieldLabelled('Email *'), 'externe@gmail.com');
      await _submit(tester);
      await tester.pumpAndSettle();

      expect(find.text('Ce rôle requiert une adresse @uac.bj'), findsNothing);
    });

    testWidgets('une adresse @uac.bj passe pour un rôle interne', (tester) async {
      await _pumpForm(tester, connectedAs: 'super_admin');

      await tester.tap(_roleDropdown());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chargé Coopération Nationale').last);
      await tester.pumpAndSettle();

      await tester.enterText(_fieldLabelled('Email *'), 'jean@uac.bj');
      await _submit(tester);
      await tester.pumpAndSettle();

      expect(find.text('Ce rôle requiert une adresse @uac.bj'), findsNothing);
    });
  });

  group('Validation des autres champs', () {
    testWidgets('le nom d\'utilisateur est obligatoire', (tester) async {
      await _pumpForm(tester, connectedAs: 'super_admin');

      await _submit(tester);
      await tester.pumpAndSettle();

      expect(find.text('Nom d\'utilisateur requis'), findsOneWidget);
    });

    testWidgets('le téléphone doit commencer par +', (tester) async {
      await _pumpForm(tester, connectedAs: 'super_admin');

      await tester.enterText(_fieldLabelled('Téléphone'), '0197000000');
      await _submit(tester);
      await tester.pumpAndSettle();

      expect(find.text('Le numéro doit commencer par +'), findsOneWidget);
    });

    testWidgets('un téléphone au format international passe', (tester) async {
      await _pumpForm(tester, connectedAs: 'super_admin');

      await tester.enterText(_fieldLabelled('Téléphone'), '+22997000000');
      await _submit(tester);
      await tester.pumpAndSettle();

      expect(find.text('Le numéro doit commencer par +'), findsNothing);
    });

    testWidgets('un téléphone vide est accepté (champ optionnel)',
        (tester) async {
      await _pumpForm(tester, connectedAs: 'super_admin');

      await _submit(tester);
      await tester.pumpAndSettle();

      expect(find.text('Le numéro doit commencer par +'), findsNothing);
    });

    testWidgets('l\'entité est obligatoire à la création', (tester) async {
      await _pumpForm(tester, connectedAs: 'super_admin');

      await _submit(tester);
      await tester.pumpAndSettle();

      expect(find.text('Entité requise'), findsWidgets);
    });
  });

  group('Mode édition', () {
    const existing = AppUser(
      id: 5,
      email: 'marie@uac.bj',
      username: 'marie',
      role: 'Chargé Coopération Nationale',
      firstName: 'Marie',
      lastName: 'Agbo',
    );

    testWidgets('pré-remplit les champs de l\'utilisateur', (tester) async {
      await _pumpForm(tester, connectedAs: 'Super Administrateur', editing: existing);

      expect(find.text('Marie'), findsOneWidget);
      expect(find.text('Agbo'), findsOneWidget);
      expect(find.text('marie'), findsOneWidget);
    });

    testWidgets('ne propose pas de changer le rôle', (tester) async {
      await _pumpForm(tester, connectedAs: 'Super Administrateur', editing: existing);

      expect(_roleDropdown(), findsNothing,
          reason: 'le rôle et l\'entité ne se modifient qu\'à la création');
    });
  });

  group('Mise en page', () {
    testWidgets('ne déborde pas sur un écran étroit', (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await _pumpForm(tester, connectedAs: 'super_admin');

      expect(tester.takeException(), isNull);
    });
  });
}
