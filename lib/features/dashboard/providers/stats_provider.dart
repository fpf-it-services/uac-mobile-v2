import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/dashboard/data/stats_service.dart';
import 'package:uac_app/features/dashboard/models/dashboard_stats.dart';

final statsServiceProvider = Provider<StatsService>(
  (ref) => StatsService(ref.watch(httpClientProvider)),
);

final dashboardStatsProvider =
    AsyncNotifierProvider<DashboardStatsNotifier, DashboardStats>(
  DashboardStatsNotifier.new,
);

class DashboardStatsNotifier extends AsyncNotifier<DashboardStats> {
  @override
  Future<DashboardStats> build() =>
      ref.read(statsServiceProvider).getDashboardStats();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(statsServiceProvider).getDashboardStats(),
    );
  }
}

final appStatsProvider =
    AsyncNotifierProvider<AppStatsNotifier, AppStats>(AppStatsNotifier.new);

class AppStatsNotifier extends AsyncNotifier<AppStats> {
  @override
  Future<AppStats> build() =>
      ref.read(statsServiceProvider).getAppStats();

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(statsServiceProvider).getAppStats(),
    );
  }
}
