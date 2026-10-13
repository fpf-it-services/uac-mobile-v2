/// Gardes de navigation par rôle — `resolveRedirect`.
///
/// Couvre les 9 rôles de l'application sur chaque route protégée, plus les
/// chemins qui ont causé des régressions en production : écran de mise à jour
/// forcée et séquence de splash.
import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/shell/app_router.dart';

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

/// Appel par défaut : utilisateur connecté, splash terminé, pas de mise à jour.
String? redirectFor(
  String location, {
  String? role = 'super_admin',
  bool forceUpdate = false,
  bool authIsLoading = false,
  bool isAuthenticated = true,
  bool splashComplete = true,
}) =>
    resolveRedirect(
      location: location,
      forceUpdate: forceUpdate,
      authIsLoading: authIsLoading,
      isAuthenticated: isAuthenticated,
      role: role,
      splashComplete: splashComplete,
    );

/// Renvoie les rôles pour lesquels [location] est accessible (pas de redirection).
Set<String> rolesAllowedOn(String location) => {
      for (final role in allRoles)
        if (redirectFor(location, role: role) == null) role,
    };

void main() {
  group('Mise à jour forcée', () {
    test('toute route est déroutée vers /update-required', () {
      for (final loc in ['/', '/public', '/login', '/profile', '/admin/users']) {
        expect(redirectFor(loc, forceUpdate: true), '/update-required');
      }
    });

    test('/update-required ne boucle pas sur elle-même', () {
      // Régression : une redirection vers soi-même provoquait un écran noir.
      expect(redirectFor('/update-required', forceUpdate: true), isNull);
    });

    test('prime sur le splash et sur l\'authentification', () {
      expect(
        redirectFor('/splash',
            forceUpdate: true, splashComplete: false, isAuthenticated: false),
        '/update-required',
      );
    });

    test('s\'applique à tous les rôles', () {
      for (final role in allRoles) {
        expect(redirectFor('/', role: role, forceUpdate: true), '/update-required');
      }
    });
  });

  group('Splash', () {
    test('tout est dérouté vers /splash tant qu\'il n\'est pas terminé', () {
      for (final loc in ['/', '/public', '/login']) {
        expect(redirectFor(loc, splashComplete: false), '/splash');
      }
    });

    test('/splash ne boucle pas sur elle-même', () {
      expect(redirectFor('/splash', splashComplete: false), isNull);
    });

    test('splash terminé : connecté -> /, anonyme -> /public', () {
      expect(redirectFor('/splash', isAuthenticated: true), '/');
      expect(redirectFor('/splash', isAuthenticated: false), '/public');
    });

    test('auth en cours de chargement : aucune redirection', () {
      expect(redirectFor('/', authIsLoading: true), isNull);
    });
  });

  group('Garde d\'authentification', () {
    test('un anonyme sur une route privée part vers /public', () {
      for (final loc in ['/', '/profile', '/projects', '/settings']) {
        expect(redirectFor(loc, isAuthenticated: false, role: null), '/public');
      }
    });

    test('un anonyme accède aux routes d\'authentification', () {
      for (final loc in ['/login', '/otp', '/forgot-password', '/reset-password']) {
        expect(redirectFor(loc, isAuthenticated: false, role: null), isNull);
      }
    });

    test('un anonyme accède à l\'espace public et au chat IA', () {
      for (final loc in ['/public', '/public/map', '/ai-chat']) {
        expect(redirectFor(loc, isAuthenticated: false, role: null), isNull);
      }
    });

    test('un utilisateur connecté est renvoyé hors des routes d\'authentification', () {
      for (final role in allRoles) {
        expect(redirectFor('/login', role: role), '/');
      }
    });
  });

  group('Dashboard du partenaire national', () {
    test('partenaire_national est redirigé vers son espace dédié', () {
      expect(redirectFor('/', role: 'partenaire_national'), '/partner-dashboard');
    });

    test('les autres rôles restent sur le dashboard standard', () {
      for (final role in allRoles.where((r) => r != 'partenaire_national')) {
        expect(redirectFor('/', role: role), isNull, reason: role);
      }
    });
  });

  group('Garde /admin', () {
    test('seuls les rôles admin et chargés y accèdent', () {
      expect(
        rolesAllowedOn('/admin/users'),
        {
          'super_admin', 'admin', 'admin_national', 'admin_international',
          'charge_cooperation_national', 'charge_cooperation_international',
          'charge_cooperation_entite',
        },
      );
    });

    test('porteur et partenaire sont refusés', () {
      for (final role in ['porteur_projets', 'partenaire_national']) {
        expect(redirectFor('/admin/users', role: role), '/');
      }
    });

    test('routes réservées au super admin', () {
      for (final loc in [
        '/admin/stats',
        '/admin/audit',
        '/admin/agreement-categories',
        '/admin/partner-categories',
        '/admin/email-config',
      ]) {
        expect(rolesAllowedOn(loc), {'super_admin', 'admin'}, reason: loc);
      }
    });

    test('routes réservées au scope national', () {
      for (final loc in ['/admin/national-partner-accounts', '/admin/national-stats']) {
        expect(
          rolesAllowedOn(loc),
          {'super_admin', 'admin', 'admin_national', 'charge_cooperation_national'},
          reason: loc,
        );
      }
    });

    test('routes réservées au scope international', () {
      for (final loc in ['/admin/international-users', '/admin/international-stats']) {
        expect(
          rolesAllowedOn(loc),
          {
            'super_admin', 'admin', 'admin_international',
            'charge_cooperation_international', 'charge_cooperation_entite',
          },
          reason: loc,
        );
      }
    });

    test('fiches de collecte : scope national uniquement', () {
      expect(
        rolesAllowedOn('/admin/partner-collection-forms'),
        {'super_admin', 'admin', 'admin_national', 'charge_cooperation_national'},
      );
    });
  });

  group('Garde /reports/annual', () {
    test('scope international uniquement', () {
      expect(
        rolesAllowedOn('/reports/annual'),
        {
          'super_admin', 'admin', 'admin_international',
          'charge_cooperation_international', 'charge_cooperation_entite',
        },
      );
    });

    test('le scope national est refusé', () {
      for (final role in ['admin_national', 'charge_cooperation_national']) {
        expect(redirectFor('/reports/annual', role: role), '/');
      }
    });
  });

  group('Garde /my-projects', () {
    test('porteur_projets uniquement', () {
      expect(rolesAllowedOn('/my-projects'), {'porteur_projets'});
    });

    test('même le super admin est redirigé', () {
      expect(redirectFor('/my-projects', role: 'super_admin'), '/');
    });
  });

  group('Garde /partner-collection', () {
    test('partenaire national et gestionnaires du scope national', () {
      expect(
        rolesAllowedOn('/partner-collection'),
        {
          'super_admin', 'admin', 'admin_national',
          'charge_cooperation_national', 'partenaire_national',
        },
      );
    });

    test('le scope international est refusé', () {
      for (final role in [
        'admin_international',
        'charge_cooperation_international',
        'charge_cooperation_entite',
        'porteur_projets',
      ]) {
        expect(redirectFor('/partner-collection', role: role), '/', reason: role);
      }
    });

    test('la sous-route /partner-collection/new suit la même garde', () {
      expect(redirectFor('/partner-collection/new', role: 'porteur_projets'), '/');
      expect(redirectFor('/partner-collection/new', role: 'partenaire_national'), isNull);
    });
  });

  group('Routes communes ouvertes à tous les rôles connectés', () {
    test('profil, paramètres, notifications, aide', () {
      for (final loc in [
        '/profile',
        '/settings',
        '/notifications',
        '/help/manual',
        '/help/quick',
        '/profile/change-password',
        '/notifications/preferences',
      ]) {
        expect(rolesAllowedOn(loc).length, allRoles.length, reason: loc);
      }
    });

    test('partenariats, projets, accords', () {
      for (final loc in ['/partnerships', '/projects', '/agreements']) {
        expect(rolesAllowedOn(loc).length, allRoles.length, reason: loc);
      }
    });
  });

  group('Rôle absent ou inconnu', () {
    test('un rôle null sur une route admin est refusé', () {
      expect(redirectFor('/admin/users', role: null), '/');
    });

    test('un rôle inconnu est traité comme non autorisé', () {
      expect(redirectFor('/admin/users', role: 'role_inexistant'), '/');
      expect(redirectFor('/my-projects', role: 'role_inexistant'), '/');
    });

    test('un rôle inconnu garde l\'accès aux routes communes', () {
      expect(redirectFor('/profile', role: 'role_inexistant'), isNull);
    });
  });
}
