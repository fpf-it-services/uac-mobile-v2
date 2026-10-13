import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/auth/models/auth_state.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/models/user.dart';

/// Les 9 rôles applicatifs.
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

AppUser userWith(String role, {int? entityId, String cooperationScope = ''}) =>
    AppUser(
      id: 1,
      email: '$role@uac.bj',
      username: role,
      role: role,
      entityId: entityId,
      cooperationScope: cooperationScope,
    );

/// Notifier d'auth figé : évite le stockage sécurisé et les appels réseau.
class FakeAuthNotifier extends AuthNotifier {
  FakeAuthNotifier(this._state);
  final AuthState _state;

  @override
  Future<AuthState> build() async => _state;
}

/// Override d'`authProvider` positionnant un utilisateur connecté.
Override authenticatedAs(String role, {int? entityId}) =>
    authProvider.overrideWith(
      () => FakeAuthNotifier(
        AuthState(
          isAuthenticated: true,
          accessToken: 'jeton-de-test',
          user: userWith(role, entityId: entityId),
        ),
      ),
    );

/// Override d'`authProvider` pour un visiteur non connecté.
Override get anonymous =>
    authProvider.overrideWith(() => FakeAuthNotifier(AuthState.unauthenticated));
