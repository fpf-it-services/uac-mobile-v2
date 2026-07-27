import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/public_space/providers/public_scope_provider.dart';

/// Fetches public stats (no auth required) filtered by cooperation scope.
final publicStatsProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final client = ref.watch(httpClientProvider);
  final scope = ref.watch(publicScopeProvider);
  final scopeParam = scope == CooperationScope.national ? 'national' : 'international';
  return await client.get(
    ApiConstants.dashboardStats,
    query: {'scope': scopeParam},
    auth: false,
  ) as Map<String, dynamic>;
});

/// Fetches public project statistics (no auth required).
final publicProjectStatsProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final client = ref.watch(httpClientProvider);
  final scope = ref.watch(publicScopeProvider);
  final scopeParam = scope == CooperationScope.national ? 'national' : 'international';
  return await client.get(
    ApiConstants.publicProjectStats,
    query: {'scope': scopeParam},
    auth: false,
  ) as Map<String, dynamic>;
});
