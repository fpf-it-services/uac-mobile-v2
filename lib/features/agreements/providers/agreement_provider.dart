import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/agreements/data/agreement_service.dart';
import 'package:uac_app/features/agreements/models/agreement.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/partnerships/models/partnership_filter.dart';
import 'package:uac_app/features/partnerships/providers/partnership_provider.dart';
import 'package:uac_app/shared/models/pagination.dart';

final agreementServiceProvider = Provider<AgreementService>(
  (ref) => AgreementService(ref.watch(httpClientProvider)),
);

// ─── Form support providers (shared by upload + edit screens) ─────────────────

final agreementCategoriesProvider =
    FutureProvider.autoDispose<List<AgreementCategory>>(
  (ref) => ref.read(agreementServiceProvider).getCategories(),
);

final agreementFormFilterProvider =
    FutureProvider.autoDispose<PartnershipFilterData>(
  (ref) => ref.read(partnershipServiceProvider).getFilterData(),
);

final agreementModelsProvider =
    AsyncNotifierProvider<AgreementModelsNotifier, PaginatedResponse<AgreementModel>>(
  AgreementModelsNotifier.new,
);

class AgreementModelsNotifier
    extends AsyncNotifier<PaginatedResponse<AgreementModel>> {
  @override
  Future<PaginatedResponse<AgreementModel>> build() =>
      ref.read(agreementServiceProvider).getAgreementModels();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
        () => ref.read(agreementServiceProvider).getAgreementModels());
  }
}

// Full agreement detail (fetches file URL and all fields)
final agreementDetailProvider =
    FutureProvider.autoDispose.family<Agreement, int>(
  (ref, id) => ref.read(agreementServiceProvider).getAgreement(id),
);

final agreementsProvider =
    AsyncNotifierProvider<AgreementsNotifier, PaginatedResponse<Agreement>>(
  AgreementsNotifier.new,
);

class AgreementsNotifier extends AsyncNotifier<PaginatedResponse<Agreement>> {
  @override
  Future<PaginatedResponse<Agreement>> build() {
    // Le backend filtre automatiquement par rôle (admin_national → nationale,
    // admin_international/charge_international → internationale, super_admin/admin → tout)
    return ref.read(agreementServiceProvider).getAgreements();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(agreementServiceProvider).getAgreements(),
    );
  }
}
