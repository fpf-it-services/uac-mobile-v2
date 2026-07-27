import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/agreements/data/agreement_service.dart';
import 'package:uac_app/features/agreements/models/agreement.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/partnerships/models/partnership_filter.dart';
import 'package:uac_app/features/partnerships/providers/partnership_provider.dart';
import 'package:uac_app/shared/models/pagination.dart';
import 'package:uac_app/shared/providers/user_scope_provider.dart';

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
    // TODO: Le filtrage par scope nécessite que le backend API supporte
    // le paramètre 'cooperation_scope' ou que le modèle Agreement inclue
    // le scope du partenariat parent.
    // 
    // Pour l'instant, les accords ne sont PAS filtrés par scope.
    // Les chargés de coopération verront TOUS les accords.
    //
    // Solution backend recommandée :
    // - Ajouter un paramètre ?cooperation_scope=national|international à l'API /api/v1/agreements/
    // - L'API filtre les accords dont le partnership.cooperation_scope correspond
    
    final userScope = ref.watch(userCooperationScopeProvider);
    
    return ref.read(agreementServiceProvider).getAgreements(
      // cooperationScope: userScope, // À activer quand l'API le supporte
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      final userScope = ref.read(userCooperationScopeProvider);
      
      return ref.read(agreementServiceProvider).getAgreements(
        // cooperationScope: userScope, // À activer quand l'API le supporte
      );
    });
  }
}
