import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/admin/data/admin_stats_service.dart';
import 'package:uac_app/features/admin/models/admin_stats.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

final userStatsProvider = FutureProvider<AdminUserStats>((ref) async {
  final client = ref.read(httpClientProvider);
  return AdminStatsService(client).getUserStats();
});

final downloadStatsProvider = FutureProvider<AdminDownloadStats>((ref) async {
  final client = ref.read(httpClientProvider);
  return AdminStatsService(client).getDownloadStats();
});

final activityTimelineProvider =
    FutureProvider.family<ActivityTimeline, int>((ref, period) async {
  final client = ref.read(httpClientProvider);
  return AdminStatsService(client).getActivityTimeline(period: period);
});
