import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/partner_collection/data/partner_collection_service.dart';
import 'package:uac_app/features/partner_collection/models/partner_collection.dart';
import 'package:uac_app/shared/models/pagination.dart';

// ─── Service Provider ────────────────────────────────────────────────────────

final partnerCollectionServiceProvider = Provider<PartnerCollectionService>((ref) {
  return PartnerCollectionService(ref.watch(httpClientProvider));
});

// ─── Reference Data Provider (auto-dispose) ──────────────────────────────────

final partnerCollectionRefDataProvider = FutureProvider.autoDispose((ref) {
  return ref.read(partnerCollectionServiceProvider).getReferenceData();
});

// ─── Forms list (AsyncNotifier) ──────────────────────────────────────────────

class PartnerCollectionFormsNotifier
    extends AsyncNotifier<PaginatedResponse<PartnerCollectionForm>> {
  @override
  Future<PaginatedResponse<PartnerCollectionForm>> build() async {
    return ref.read(partnerCollectionServiceProvider).getForms();
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }
}

final partnerCollectionFormsProvider = AsyncNotifierProvider<
    PartnerCollectionFormsNotifier,
    PaginatedResponse<PartnerCollectionForm>>(PartnerCollectionFormsNotifier.new);
