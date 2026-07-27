import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/partnerships/data/partnership_service.dart';
import 'package:uac_app/features/partnerships/models/partnership.dart';
import 'package:uac_app/shared/models/pagination.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';

final partnershipServiceProvider = Provider<PartnershipService>(
  (ref) => PartnershipService(ref.watch(httpClientProvider)),
);

// ─── Filter state ────────────────────────────────────────────────────────────

class PartnershipFilter {
  const PartnershipFilter({
    this.status,
    this.cooperationScope,
    this.search,
    this.page = 1,
  });

  final String? status;
  final String? cooperationScope;
  final String? search;
  final int page;

  PartnershipFilter copyWith({
    String? status,
    String? cooperationScope,
    String? search,
    int? page,
    bool clearStatus = false,
    bool clearScope = false,
    bool clearSearch = false,
  }) =>
      PartnershipFilter(
        status: clearStatus ? null : status ?? this.status,
        cooperationScope:
            clearScope ? null : cooperationScope ?? this.cooperationScope,
        search: clearSearch ? null : search ?? this.search,
        page: page ?? this.page,
      );
}

final partnershipFilterProvider =
    NotifierProvider<PartnershipFilterNotifier, PartnershipFilter>(
  PartnershipFilterNotifier.new,
);

class PartnershipFilterNotifier extends Notifier<PartnershipFilter> {
  @override
  PartnershipFilter build() => const PartnershipFilter();

  void setStatus(String? status) =>
      state = state.copyWith(status: status, clearStatus: status == null, page: 1);

  void setScope(String? scope) =>
      state = state.copyWith(
          cooperationScope: scope, clearScope: scope == null, page: 1);

  void setSearch(String? search) =>
      state = state.copyWith(search: search, clearSearch: search == null, page: 1);

  void nextPage() => state = state.copyWith(page: state.page + 1);
  void prevPage() {
    if (state.page > 1) state = state.copyWith(page: state.page - 1);
  }

  void reset() => state = const PartnershipFilter();
}

// ─── List provider ───────────────────────────────────────────────────────────

final partnershipsProvider =
    AsyncNotifierProvider<PartnershipsNotifier, PaginatedResponse<Partnership>>(
  PartnershipsNotifier.new,
);

class PartnershipsNotifier
    extends AsyncNotifier<PaginatedResponse<Partnership>> {
  @override
  Future<PaginatedResponse<Partnership>> build() {
    final filter = ref.watch(partnershipFilterProvider);
    final userScope = ref.watch(userCooperationScopeProvider);
    
    // Si l'utilisateur a un scope (charge de coop), on force le filtre
    // Sinon (admin, super_admin), on utilise le filtre manuel
    final effectiveScope = userScope ?? filter.cooperationScope;
    
    return ref.read(partnershipServiceProvider).getPartnerships(
          page: filter.page,
          status: filter.status,
          cooperationScope: effectiveScope,
          search: filter.search,
        );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      final filter = ref.read(partnershipFilterProvider);
      final userScope = ref.read(userCooperationScopeProvider);
      final effectiveScope = userScope ?? filter.cooperationScope;
      
      return ref.read(partnershipServiceProvider).getPartnerships(
            page: filter.page,
            status: filter.status,
            cooperationScope: effectiveScope,
            search: filter.search,
          );
    });
  }
}

// ─── Stats provider ──────────────────────────────────────────────────────────

final partnershipStatsProvider =
    AsyncNotifierProvider<PartnershipStatsNotifier, PartnershipStats>(
  PartnershipStatsNotifier.new,
);

class PartnershipStatsNotifier extends AsyncNotifier<PartnershipStats> {
  @override
  Future<PartnershipStats> build() =>
      ref.read(partnershipServiceProvider).getStats();
}
