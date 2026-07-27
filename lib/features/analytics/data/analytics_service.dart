import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';

class AnalyticsService {
  const AnalyticsService(this._client);
  final HttpClient _client;

  Future<List<Map<String, dynamic>>> getPartnershipsOverTime({String? scope}) async {
    final query = <String, String>{};
    if (scope != null) query['scope'] = scope;
    final response = await _client.get(ApiConstants.partnershipsOverTime,
        query: query.isEmpty ? null : query);
    return _toList(response);
  }

  Future<List<Map<String, dynamic>>> getPartnershipsByType({String? scope}) async {
    final query = <String, String>{};
    if (scope != null) query['scope'] = scope;
    final response = await _client.get(ApiConstants.partnershipsByType,
        query: query.isEmpty ? null : query);
    return _toList(response);
  }

  Future<List<Map<String, dynamic>>> getPartnershipsByRegion({String? scope}) async {
    final query = <String, String>{};
    if (scope != null) query['scope'] = scope;
    final response = await _client.get(ApiConstants.partnershipsByRegion,
        query: query.isEmpty ? null : query);
    return _toList(response);
  }

  Future<List<Map<String, dynamic>>> getPartnershipsByPartnerCategory({String? scope}) async {
    final query = <String, String>{};
    if (scope != null) query['scope'] = scope;
    final response = await _client.get(ApiConstants.partnershipsByPartnerCategory,
        query: query.isEmpty ? null : query);
    return _toList(response);
  }

  static List<Map<String, dynamic>> _toList(dynamic response) {
    if (response is List) {
      return response.whereType<Map<String, dynamic>>().toList();
    }
    if (response is Map<String, dynamic>) {
      final data = response['data'] ?? response['results'] ?? response;
      if (data is List) {
        return data.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }
}
