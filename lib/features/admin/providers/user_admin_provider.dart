import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/admin/data/user_admin_service.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/shared/models/user.dart';

// ─── Service Provider ────────────────────────────────────────────────────────

final userAdminServiceProvider = Provider<UserAdminService>((ref) {
  return UserAdminService(ref.watch(httpClientProvider));
});

// ─── Entities (for create user form) ─────────────────────────────────────────

final entitiesProvider = FutureProvider<List<({String name, String slug})>>((ref) async {
  final service = ref.read(userAdminServiceProvider);
  return service.getEntities();
});

// ─── Users state notifier ────────────────────────────────────────────────────

class UsersNotifier extends AsyncNotifier<List<AppUser>> {
  @override
  Future<List<AppUser>> build() async {
    return ref.read(userAdminServiceProvider).getUsers();
  }

  Future<void> createUser(Map<String, dynamic> body) async {
    await ref.read(userAdminServiceProvider).createUser(body);
    ref.invalidateSelf();
  }

  Future<void> updateUser(int id, Map<String, dynamic> body) async {
    await ref.read(userAdminServiceProvider).updateUser(id, body);
    ref.invalidateSelf();
  }

  Future<void> deleteUser(int id) async {
    await ref.read(userAdminServiceProvider).deleteUser(id);
    ref.invalidateSelf();
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }
}

final usersProvider = AsyncNotifierProvider<UsersNotifier, List<AppUser>>(UsersNotifier.new);
