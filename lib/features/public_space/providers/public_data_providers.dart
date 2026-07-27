import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/public_space/providers/public_scope_provider.dart';

// ── Public Projects ──────────────────────────────────────────────────────────

final publicProjectsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final client = ref.watch(httpClientProvider);
  final scope = ref.watch(publicScopeProvider);
  final scopeParam = scope == CooperationScope.national ? 'national' : 'international';
  final raw = await client.get(
    ApiConstants.publicProjects,
    query: {'scope': scopeParam, 'page_size': '50'},
    auth: false,
  );
  final results = (raw is Map ? raw['results'] : raw) as List?;
  return results?.cast<Map<String, dynamic>>() ?? [];
});

// ── Agreements ───────────────────────────────────────────────────────────────

final publicAgreementsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final client = ref.watch(httpClientProvider);
  final scope = ref.watch(publicScopeProvider);
  final scopeParam = scope == CooperationScope.national ? 'national' : 'international';
  final raw = await client.get(
    ApiConstants.agreements,
    query: {'scope': scopeParam, 'page_size': '50'},
    auth: false,
  );
  final results = (raw is Map ? raw['results'] : raw) as List?;
  return results?.cast<Map<String, dynamic>>() ?? [];
});

// ── Agreement Models ─────────────────────────────────────────────────────────

final publicAgreementModelsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final client = ref.watch(httpClientProvider);
  final raw = await client.get(
    ApiConstants.agreementModelsList,
    query: {'page_size': '50'},
    auth: false,
  );
  final results = (raw is Map ? raw['results'] : raw) as List?;
  return results?.cast<Map<String, dynamic>>() ?? [];
});

// ── Partnerships (for map) ───────────────────────────────────────────────────

final publicPartnershipsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final client = ref.watch(httpClientProvider);
  final scope = ref.watch(publicScopeProvider);
  final scopeParam = scope == CooperationScope.national ? 'national' : 'international';
  final raw = await client.get(
    ApiConstants.partnerships,
    query: {'scope': scopeParam, 'page_size': '100', 'status': 'actif'},
    auth: false,
  );
  final results = (raw is Map ? raw['results'] : raw) as List?;
  return results?.cast<Map<String, dynamic>>() ?? [];
});

// ── Analytics (public) ───────────────────────────────────────────────────────

final publicPartnershipsOverTimeProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final client = ref.watch(httpClientProvider);
  final raw = await client.get(ApiConstants.partnershipsOverTime, auth: false);
  return (raw as List?)?.cast<Map<String, dynamic>>() ?? [];
});

final publicPartnershipsByTypeProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final client = ref.watch(httpClientProvider);
  final raw = await client.get(ApiConstants.partnershipsByType, auth: false);
  return (raw as List?)?.cast<Map<String, dynamic>>() ?? [];
});

final publicPartnershipsByRegionProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final client = ref.watch(httpClientProvider);
  final raw = await client.get(ApiConstants.partnershipsByRegion, auth: false);
  return (raw as List?)?.cast<Map<String, dynamic>>() ?? [];
});
