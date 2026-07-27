import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/dashboard/models/dashboard_stats.dart';

class StatsService {
  const StatsService(this._client);
  final HttpClient _client;

  Future<DashboardStats> getDashboardStats() async {
    final response = await _client.get(ApiConstants.dashboardStats);
    return DashboardStats.fromJson(response as Map<String, dynamic>);
  }

  Future<AppStats> getAppStats() async {
    final response = await _client.get(ApiConstants.appStats);
    return AppStats.fromJson(response as Map<String, dynamic>);
  }
}
