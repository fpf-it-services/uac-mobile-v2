import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/analytics/data/analytics_service.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => AnalyticsService(ref.watch(httpClientProvider)),
);

// All providers are parameterised by scope (null = global / both)
final partnershipsOverTimeProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String?>(
  (ref, scope) =>
      ref.read(analyticsServiceProvider).getPartnershipsOverTime(scope: scope),
);

final partnershipsByTypeProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String?>(
  (ref, scope) =>
      ref.read(analyticsServiceProvider).getPartnershipsByType(scope: scope),
);

final partnershipsByRegionProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String?>(
  (ref, scope) =>
      ref.read(analyticsServiceProvider).getPartnershipsByRegion(scope: scope),
);

final partnershipsByPartnerCategoryProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String?>(
  (ref, scope) =>
      ref.read(analyticsServiceProvider).getPartnershipsByPartnerCategory(scope: scope),
);
