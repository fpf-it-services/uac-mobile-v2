import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/admin/models/audit_log.dart';
import 'package:uac_app/shared/models/pagination.dart';

class AuditService {
  const AuditService(this._client);

  final HttpClient _client;

  Future<PaginatedResponse<AuditLog>> getLogs({
    String? category,
    String? severity,
    bool? success,
    String? search,
    int page = 1,
  }) async {
    final query = <String, String>{'page': '$page'};
    if (category != null) query['category'] = category;
    if (severity != null) query['severity'] = severity;
    if (success != null) query['success'] = success ? 'true' : 'false';
    if (search != null && search.isNotEmpty) query['search'] = search;

    final data = await _client.get(ApiConstants.auditLogs, query: query);
    return PaginatedResponse.fromJson(
      data as Map<String, dynamic>,
      AuditLog.fromJson,
    );
  }

  Future<AuditSummary> getSummary() async {
    final data = await _client.get(ApiConstants.auditLogsSummary);
    final inner = (data as Map<String, dynamic>)['data'] as Map<String, dynamic>? ?? data;
    return AuditSummary.fromJson(inner);
  }
}
