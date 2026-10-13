import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/partner_collection/models/partner_collection.dart';
import 'package:uac_app/shared/models/pagination.dart';

class PartnerCollectionService {
  const PartnerCollectionService(this._client);
  final HttpClient _client;

  Future<PartnerCollectionRefData> getReferenceData() async {
    final response = await _client.get(ApiConstants.partnerCollectionReferenceData);
    return PartnerCollectionRefData.fromJson(response as Map<String, dynamic>);
  }

  Future<PaginatedResponse<PartnerCollectionForm>> getForms({int page = 1}) async {
    final response = await _client.get(
      ApiConstants.partnerCollectionForms,
      query: {'page': page.toString()},
    );
    return PaginatedResponse.fromJson(
      response as Map<String, dynamic>,
      PartnerCollectionForm.fromJson,
    );
  }

  /// Admin: Liste toutes les fiches (avec filtres optionnels)
  Future<List<Map<String, dynamic>>> listAllForms({
    String? status,
    String? period,
    String? partnerName,
  }) async {
    final query = <String, String>{};
    if (status != null && status != 'all') query['status'] = status;
    if (period != null && period.isNotEmpty) query['period'] = period;
    if (partnerName != null && partnerName.isNotEmpty) query['partner_name'] = partnerName;

    final response = await _client.get(ApiConstants.partnerCollectionForms, query: query.isNotEmpty ? query : null);
    
    if (response is Map<String, dynamic> && response['results'] is List) {
      return List<Map<String, dynamic>>.from(response['results']);
    } else if (response is List) {
      return List<Map<String, dynamic>>.from(response);
    }
    return [];
  }

  Future<void> approveForm(int id) async {
    await _client.post('${ApiConstants.partnerCollectionForms}$id/validate/');
  }

  Future<void> rejectForm(int id, {String reason = ''}) async {
    await _client.post(
      '${ApiConstants.partnerCollectionForms}$id/reject/',
      body: {'reason': reason},
    );
  }

  Future<PartnerCollectionForm> submitForm({
    required String period,
    required String difficulties,
    required String suggestions,
    required List<int> objectIds,
    required List<PartnerCollectionActivity> activities,
  }) async {
    final body = <String, dynamic>{
      'period': period,
      'difficulties': difficulties,
      'suggestions': suggestions,
      'objects': objectIds,
      'activities': activities.map((a) => a.toJson()).toList(),
    };
    final response = await _client.post(ApiConstants.partnerCollectionForms, body: body);
    return PartnerCollectionForm.fromJson(response as Map<String, dynamic>);
  }
}
