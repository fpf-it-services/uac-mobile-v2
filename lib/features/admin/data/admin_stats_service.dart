import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/admin/models/admin_stats.dart';

class AdminStatsService {
  const AdminStatsService(this._client);

  final HttpClient _client;

  Future<AdminUserStats> getUserStats() async {
    final data = await _client.get(ApiConstants.userStats);
    final inner = (data as Map<String, dynamic>)['data'] as Map<String, dynamic>? ?? data;
    return AdminUserStats.fromJson(inner);
  }

  Future<AdminDownloadStats> getDownloadStats() async {
    final data = await _client.get(ApiConstants.downloadStats);
    final inner = (data as Map<String, dynamic>)['data'] as Map<String, dynamic>? ?? data;
    return AdminDownloadStats.fromJson(inner);
  }

  Future<ActivityTimeline> getActivityTimeline({int period = 7}) async {
    final data = await _client.get(
      ApiConstants.activityTimeline,
      query: {'period': '$period'},
    );
    return ActivityTimeline.fromJson(data as Map<String, dynamic>);
  }
}
