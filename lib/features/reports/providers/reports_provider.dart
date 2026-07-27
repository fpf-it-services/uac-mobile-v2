import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/reports/data/reports_service.dart';
import 'package:uac_app/features/reports/models/annual_report.dart';
import 'package:uac_app/shared/models/pagination.dart';

final reportsServiceProvider = Provider<ReportsService>(
  (ref) => ReportsService(ref.watch(httpClientProvider)),
);

final selectedReportYearProvider = StateProvider<int?>((_) => null);

final reportsProvider =
    AsyncNotifierProvider<ReportsNotifier, PaginatedResponse<AnnualReport>>(
  ReportsNotifier.new,
);

class ReportsNotifier
    extends AsyncNotifier<PaginatedResponse<AnnualReport>> {
  @override
  Future<PaginatedResponse<AnnualReport>> build() {
    final year = ref.watch(selectedReportYearProvider);
    return ref.read(reportsServiceProvider).getReports(year: year);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final year = ref.read(selectedReportYearProvider);
    state = await AsyncValue.guard(
      () => ref.read(reportsServiceProvider).getReports(year: year),
    );
  }
}
