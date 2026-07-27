import 'package:file_picker/file_picker.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/partnerships/models/partnership.dart';
import 'package:uac_app/features/partnerships/models/partnership_filter.dart';
import 'package:uac_app/shared/models/pagination.dart';

class PartnershipService {
  const PartnershipService(this._client);
  final HttpClient _client;

  Future<PaginatedResponse<Partnership>> getPartnerships({
    int page = 1,
    String? status,
    String? cooperationScope,
    String? search,
  }) async {
    final params = <String, String>{'page': page.toString()};
    if (status != null) params['status'] = status;
    if (cooperationScope != null) params['cooperation_type'] = cooperationScope;
    if (search != null && search.isNotEmpty) params['search'] = search;

    final response = await _client.get(
      ApiConstants.partnerships,
      query: params,
    );
    return PaginatedResponse.fromJson(
      response as Map<String, dynamic>,
      Partnership.fromJson,
    );
  }

  Future<Partnership> getPartnership(String slug) async {
    final response = await _client.get('${ApiConstants.partnerships}$slug/');
    return Partnership.fromJson(response as Map<String, dynamic>);
  }

  Future<PartnershipStats> getStats() async {
    final response = await _client.get(ApiConstants.partnershipStats);
    return PartnershipStats.fromJson(response as Map<String, dynamic>);
  }

  Future<Partnership> createPartnership(
    Map<String, dynamic> body, {
    List<PlatformFile>? documents,
  }) async {
    if (documents != null && documents.isNotEmpty) {
      final filesList = documents
          .where((d) => d.bytes != null)
          .map((d) => {'bytes': List<int>.from(d.bytes!), 'filename': d.name})
          .toList();
      final response = await _client.postMultipart(
        ApiConstants.partnerships,
        fields: body,
        files: {'documents': filesList},
      );
      return Partnership.fromJson(response as Map<String, dynamic>);
    }
    final response = await _client.post(ApiConstants.partnerships, body: body);
    return Partnership.fromJson(response as Map<String, dynamic>);
  }

  Future<Partnership> updatePartnership(
    String slug,
    Map<String, dynamic> body, {
    List<PlatformFile>? documents,
  }) async {
    if (documents != null && documents.isNotEmpty) {
      final filesList = documents
          .where((d) => d.bytes != null)
          .map((d) => {'bytes': List<int>.from(d.bytes!), 'filename': d.name})
          .toList();
      final response = await _client.patchMultipart(
        '${ApiConstants.partnerships}$slug/',
        fields: body,
        files: {'documents': filesList},
      );
      return Partnership.fromJson(response as Map<String, dynamic>);
    }
    final response =
        await _client.patch('${ApiConstants.partnerships}$slug/', body: body);
    return Partnership.fromJson(response as Map<String, dynamic>);
  }

  Future<void> deletePartnership(String slug) async {
    await _client.delete('${ApiConstants.partnerships}$slug/');
  }

  Future<PartnershipFilterData> getFilterData({String? cooperationType}) async {
    final params = cooperationType != null ? {'cooperation_type': cooperationType} : null;
    final response = await _client.get(ApiConstants.partnershipFilterData, query: params);
    return PartnershipFilterData.fromJson(response as Map<String, dynamic>);
  }

  Future<PFilterObject> createObject(String name) async {
    final response = await _client.post(
      ApiConstants.partnershipObjects,
      body: {'name': name},
    );
    return PFilterObject.fromJson(response as Map<String, dynamic>);
  }
}
