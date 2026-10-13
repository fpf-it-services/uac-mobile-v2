/// Sérialisation du modèle utilisateur — JWT et JSON de profil.
///
/// Le rôle et le périmètre proviennent de ces deux sources : une erreur de
/// parsing ici se traduit directement par un mauvais affichage des permissions.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/shared/models/user.dart';

void main() {
  group('AppUser.fromJwt', () {
    test('lit les champs du jeton', () {
      final u = AppUser.fromJwt({
        'user_id': 7,
        'email': 'jean@uac.bj',
        'username': 'jean',
        'role': 'admin_national',
        'entity_id': 3,
        'cooperation_scope': 'national',
      });

      expect(u.id, 7);
      expect(u.email, 'jean@uac.bj');
      expect(u.username, 'jean');
      expect(u.role, 'admin_national');
      expect(u.entityId, 3);
      expect(u.cooperationScope, 'national');
    });

    test('accepte un user_id transmis en chaîne', () {
      // SimpleJWT sérialise user_id en String selon la configuration.
      expect(AppUser.fromJwt({'user_id': '42'}).id, 42);
    });

    test('un user_id illisible retombe sur 0', () {
      expect(AppUser.fromJwt({'user_id': 'abc'}).id, 0);
      expect(AppUser.fromJwt({}).id, 0);
    });

    test('rôle par défaut : porteur_projets', () {
      expect(AppUser.fromJwt({}).role, 'porteur_projets');
    });

    test('un jeton vide ne lève pas', () {
      final u = AppUser.fromJwt({});
      expect(u.email, '');
      expect(u.username, '');
      expect(u.cooperationScope, '');
    });
  });

  group('AppUser.fromJson', () {
    test('lit un profil complet', () {
      final u = AppUser.fromJson({
        'id': 12,
        'email': 'marie@uac.bj',
        'username': 'marie',
        'role': 'charge_cooperation_entite',
        'first_name': 'Marie',
        'last_name': 'Agbo',
        'phone_number': '+22912345678',
        'bio': 'Chargée de coopération',
        'entity': 5,
        'entity_name': 'FAST',
        'entity_slug': 'fast',
        'cooperation_scope': 'both',
        'email_otp_enabled': true,
        'is_active': false,
      });

      expect(u.id, 12);
      expect(u.fullName, 'Marie Agbo');
      expect(u.role, 'charge_cooperation_entite');
      expect(u.entityId, 5);
      expect(u.entityName, 'FAST');
      expect(u.entitySlug, 'fast');
      expect(u.cooperationScope, 'both');
      expect(u.emailOtpEnabled, isTrue);
      expect(u.isActive, isFalse);
    });

    test('accepte les deux orthographes du slug d\'entité', () {
      expect(AppUser.fromJson({'entity_slug': 'fast'}).entitySlug, 'fast');
      expect(AppUser.fromJson({'entitySlug': 'fsa'}).entitySlug, 'fsa');
    });

    test('valeurs par défaut sur un JSON vide', () {
      final u = AppUser.fromJson({});
      expect(u.id, 0);
      expect(u.role, 'porteur_projets');
      expect(u.isActive, isTrue, reason: 'un compte est actif par défaut');
      expect(u.emailOtpEnabled, isFalse);
    });

    test('les champs optionnels absents restent null', () {
      final u = AppUser.fromJson({'id': 1});
      expect(u.firstName, isNull);
      expect(u.lastName, isNull);
      expect(u.entityId, isNull);
    });
  });

  group('toJson', () {
    test('omet les champs optionnels nuls', () {
      const u = AppUser(
        id: 1, email: 'a@uac.bj', username: 'a', role: 'porteur_projets',
      );
      final json = u.toJson();

      expect(json.containsKey('first_name'), isFalse);
      expect(json.containsKey('bio'), isFalse);
      expect(json['role'], 'porteur_projets');
    });

    test('conserve les champs renseignés', () {
      const u = AppUser(
        id: 1, email: 'a@uac.bj', username: 'a', role: 'super_admin',
        firstName: 'Jean', entityId: 2, cooperationScope: 'national',
      );
      final json = u.toJson();

      expect(json['first_name'], 'Jean');
      expect(json['entity'], 2);
      expect(json['cooperation_scope'], 'national');
    });

    test('un aller-retour JSON préserve le rôle et le périmètre', () {
      const original = AppUser(
        id: 3, email: 'b@uac.bj', username: 'b',
        role: 'charge_cooperation_international',
        cooperationScope: 'international',
      );
      final restored = AppUser.fromJson(original.toJson());

      expect(restored.role, original.role);
      expect(restored.cooperationScope, original.cooperationScope);
      expect(restored.hasInternationalScope, isTrue);
    });
  });
}
