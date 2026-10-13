/// Modèle utilisateur — prédicats de rôle et visibilité des fonctionnalités.
///
/// Chaque capacité est décrite par l'ensemble exact des rôles qui la possèdent :
/// un rôle ajouté au produit sans mise à jour de ces tables les fera échouer.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/shared/models/user.dart';

const allRoles = <String>[
  'super_admin',
  'admin',
  'admin_national',
  'admin_international',
  'charge_cooperation_national',
  'charge_cooperation_international',
  'charge_cooperation_entite',
  'porteur_projets',
  'partenaire_national',
];

AppUser userWith(String role, {String cooperationScope = ''}) => AppUser(
      id: 1,
      email: '$role@uac.bj',
      username: role,
      role: role,
      cooperationScope: cooperationScope,
    );

/// Rôles pour lesquels [capability] est vraie.
Set<String> rolesWhere(bool Function(AppUser) capability) =>
    {for (final r in allRoles) if (capability(userWith(r))) r};

void main() {
  group('Prédicats de rôle', () {
    test('isSuperAdmin', () {
      expect(rolesWhere((u) => u.isSuperAdmin), {'super_admin'});
    });

    test('isAdmin (legacy)', () {
      expect(rolesWhere((u) => u.isAdmin), {'admin'});
    });

    test('isAdminNational', () {
      expect(rolesWhere((u) => u.isAdminNational), {'admin_national'});
    });

    test('isAdminInternational', () {
      expect(rolesWhere((u) => u.isAdminInternational), {'admin_international'});
    });

    test('isAdminOrAbove couvre les 4 rôles administrateurs', () {
      expect(
        rolesWhere((u) => u.isAdminOrAbove),
        {'super_admin', 'admin', 'admin_national', 'admin_international'},
      );
    });

    test('isChargeCooperation couvre les 3 chargés', () {
      expect(
        rolesWhere((u) => u.isChargeCooperation),
        {
          'charge_cooperation_national',
          'charge_cooperation_international',
          'charge_cooperation_entite',
        },
      );
    });

    test('isPorteurProjets', () {
      expect(rolesWhere((u) => u.isPorteurProjets), {'porteur_projets'});
    });

    test('isPartenaireNational', () {
      expect(rolesWhere((u) => u.isPartenaireNational), {'partenaire_national'});
    });

    test('isEntite', () {
      expect(rolesWhere((u) => u.isEntite), {'charge_cooperation_entite'});
    });
  });

  group('Périmètres', () {
    test('hasNationalScope', () {
      expect(
        rolesWhere((u) => u.hasNationalScope),
        {'super_admin', 'admin', 'admin_national', 'charge_cooperation_national'},
      );
    });

    test('hasInternationalScope', () {
      expect(
        rolesWhere((u) => u.hasInternationalScope),
        {
          'super_admin', 'admin', 'admin_international',
          'charge_cooperation_international', 'charge_cooperation_entite',
        },
      );
    });

    test('isNational suit cooperationScope, pas le rôle', () {
      expect(userWith('porteur_projets', cooperationScope: 'national').isNational,
          isTrue);
      expect(userWith('super_admin').isNational, isFalse);
    });

    test('isInternational suit cooperationScope', () {
      expect(
        userWith('porteur_projets', cooperationScope: 'international')
            .isInternational,
        isTrue,
      );
      expect(userWith('super_admin').isInternational, isFalse);
    });
  });

  group('Visibilité des fonctionnalités', () {
    test('canSeeProjects exclut le scope national et le partenaire', () {
      expect(
        rolesWhere((u) => u.canSeeProjects),
        {
          'super_admin', 'admin', 'admin_international',
          'charge_cooperation_international', 'charge_cooperation_entite',
          'porteur_projets',
        },
      );
    });

    test('canSeeCollections est réservé au scope national', () {
      expect(
        rolesWhere((u) => u.canSeeCollections),
        {'super_admin', 'admin', 'admin_national', 'charge_cooperation_national'},
      );
    });

    test('canSeeAnnualReports est réservé au scope international', () {
      expect(
        rolesWhere((u) => u.canSeeAnnualReports),
        {
          'super_admin', 'admin', 'admin_international',
          'charge_cooperation_international', 'charge_cooperation_entite',
        },
      );
    });

    test('canSeeNationalPartners', () {
      expect(
        rolesWhere((u) => u.canSeeNationalPartners),
        {
          'super_admin', 'admin', 'admin_national',
          'charge_cooperation_national', 'charge_cooperation_entite',
        },
      );
    });

    test('le partenaire national ne voit ni projets ni rapports annuels', () {
      final u = userWith('partenaire_national');
      expect(u.canSeeProjects, isFalse);
      expect(u.canSeeAnnualReports, isFalse);
      expect(u.canSeeCollections, isFalse);
    });

    test('le porteur de projets ne voit que les projets', () {
      final u = userWith('porteur_projets');
      expect(u.canSeeProjects, isTrue);
      expect(u.canSeeCollections, isFalse);
      expect(u.canSeeAnnualReports, isFalse);
      expect(u.canSeeNationalPartners, isFalse);
    });
  });

  group('roleDisplay', () {
    const expected = {
      'super_admin': 'Super Administrateur',
      'admin': 'Administrateur',
      'admin_national': 'Admin National',
      'admin_international': 'Admin International',
      'charge_cooperation_national': 'Chargé Coopération Nationale',
      'charge_cooperation_international': 'Chargé Coopération Internationale',
      'charge_cooperation_entite': 'Chargé Coopération Entité',
      'porteur_projets': 'Porteur de Projets',
      'partenaire_national': 'Partenaire National',
    };

    test('chaque rôle a un libellé lisible', () {
      for (final role in allRoles) {
        expect(userWith(role).roleDisplay, expected[role], reason: role);
      }
    });

    test('un rôle inconnu est affiché tel quel', () {
      expect(userWith('role_futur').roleDisplay, 'role_futur');
    });
  });

  group('fullName', () {
    test('combine prénom et nom', () {
      const u = AppUser(
        id: 1, email: 'a@uac.bj', username: 'jdupont', role: 'porteur_projets',
        firstName: 'Jean', lastName: 'Dupont',
      );
      expect(u.fullName, 'Jean Dupont');
    });

    test('tolère un nom manquant', () {
      const u = AppUser(
        id: 1, email: 'a@uac.bj', username: 'jdupont', role: 'porteur_projets',
        firstName: 'Jean',
      );
      expect(u.fullName, 'Jean');
    });

    test('retombe sur le username quand le nom est absent', () {
      const u = AppUser(
        id: 1, email: 'a@uac.bj', username: 'jdupont', role: 'porteur_projets',
      );
      expect(u.fullName, 'jdupont');
    });
  });

  group('initials', () {
    test('combine les initiales du prénom et du nom', () {
      const u = AppUser(
        id: 1, email: 'a@uac.bj', username: 'jd', role: 'porteur_projets',
        firstName: 'Jean', lastName: 'Dupont',
      );
      expect(u.initials, 'JD');
    });

    test('se limite au prénom quand le nom manque', () {
      const u = AppUser(
        id: 1, email: 'a@uac.bj', username: 'jd', role: 'porteur_projets',
        firstName: 'Jean',
      );
      expect(u.initials, 'J');
    });

    test('retombe sur le username', () {
      const u = AppUser(
        id: 1, email: 'a@uac.bj', username: 'jdupont', role: 'porteur_projets',
      );
      expect(u.initials, 'J');
    });

    test('retombe sur U quand tout est vide', () {
      const u = AppUser(id: 1, email: 'a@uac.bj', username: '', role: 'x');
      expect(u.initials, 'U');
    });
  });
}
