/// Périmètre de coopération dérivé du rôle connecté.
///
/// Ce provider décide ce que l'utilisateur peut voir : un `null` rendu par
/// erreur ouvre l'accès à l'ensemble des données.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';

import '../../helpers/auth.dart';

/// Lit [provider] une fois l'état d'authentification résolu.
Future<T> readAfterAuth<T>(Override auth, ProviderListenable<T> provider) async {
  final container = ProviderContainer(overrides: [auth]);
  addTearDown(container.dispose);
  await container.read(authProvider.future);
  return container.read(provider);
}

void main() {
  group('userCooperationScopeProvider', () {
    Future<String?> scopeFor(String role) =>
        readAfterAuth(authenticatedAs(role), userCooperationScopeProvider);

    test('scope national', () async {
      expect(await scopeFor('admin_national'), 'national');
      expect(await scopeFor('charge_cooperation_national'), 'national');
    });

    test('scope international', () async {
      expect(await scopeFor('admin_international'), 'international');
      expect(await scopeFor('charge_cooperation_international'), 'international');
    });

    test('super_admin et admin ne sont pas restreints', () async {
      expect(await scopeFor('super_admin'), isNull);
      expect(await scopeFor('admin'), isNull);
    });

    test('charge entité voit les deux périmètres', () async {
      expect(await scopeFor('charge_cooperation_entite'), isNull);
    });

    test('porteur et partenaire ne sont pas restreints par ce provider', () async {
      expect(await scopeFor('porteur_projets'), isNull);
      expect(await scopeFor('partenaire_national'), isNull);
    });

    test('un visiteur anonyme n\'a pas de périmètre', () async {
      expect(await readAfterAuth(anonymous, userCooperationScopeProvider), isNull);
    });
  });

  group('isAdminLikeProvider', () {
    Future<bool> adminLikeFor(String role) =>
        readAfterAuth(authenticatedAs(role), isAdminLikeProvider);

    test('vrai pour les administrateurs globaux et les chargés scopés', () async {
      expect(await adminLikeFor('super_admin'), isTrue);
      expect(await adminLikeFor('admin'), isTrue);
      expect(await adminLikeFor('charge_cooperation_national'), isTrue);
      expect(await adminLikeFor('charge_cooperation_international'), isTrue);
    });

    test('faux pour les autres rôles', () async {
      for (final role in [
        'admin_national',
        'admin_international',
        'charge_cooperation_entite',
        'porteur_projets',
        'partenaire_national',
      ]) {
        expect(await adminLikeFor(role), isFalse, reason: role);
      }
    });

    test('faux pour un visiteur anonyme', () async {
      expect(await readAfterAuth(anonymous, isAdminLikeProvider), isFalse);
    });
  });

  group('canViewScope', () {
    test('un utilisateur sans périmètre voit tout', () {
      expect(canViewScope(null, 'national'), isTrue);
      expect(canViewScope(null, 'international'), isTrue);
      expect(canViewScope(null, null), isTrue);
    });

    test('une donnée sans périmètre est visible par tous', () {
      expect(canViewScope('national', null), isTrue);
      expect(canViewScope('national', ''), isTrue);
    });

    test('une donnée « both » est visible par tous', () {
      expect(canViewScope('national', 'both'), isTrue);
      expect(canViewScope('international', 'both'), isTrue);
    });

    test('les périmètres identiques se voient', () {
      expect(canViewScope('national', 'national'), isTrue);
      expect(canViewScope('international', 'international'), isTrue);
    });

    test('les périmètres croisés sont refusés', () {
      expect(canViewScope('national', 'international'), isFalse);
      expect(canViewScope('international', 'national'), isFalse);
    });
  });
}
