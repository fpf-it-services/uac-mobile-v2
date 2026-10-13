import 'dart:io';

import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/agreements/models/agreement.dart';
import 'package:uac_app/shared/models/pagination.dart';

class AgreementService {
  const AgreementService(this._client);
  final HttpClient _client;

  Future<PaginatedResponse<AgreementModel>> getAgreementModels({
    int page = 1,
    String? search,
    String? category,
  }) async {
    final params = <String, String>{'page': page.toString()};
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (category != null) params['category'] = category;

    final response = await _client.get(
      ApiConstants.agreementModelsList,
      query: params,
    );
    return PaginatedResponse.fromJson(
      response as Map<String, dynamic>,
      AgreementModel.fromJson,
    );
  }

  Future<PaginatedResponse<Agreement>> getAgreements({
    int page = 1,
    String? status,
    String? cooperationType,
  }) async {
    final params = <String, String>{'page': page.toString(), 'page_size': '1000'};
    if (status != null) params['status'] = status;
    if (cooperationType != null) params['cooperation_type'] = cooperationType;

    final response = await _client.get(
      ApiConstants.agreements,
      query: params,
    );
    return PaginatedResponse.fromJson(
      response as Map<String, dynamic>,
      Agreement.fromJson,
    );
  }

  Future<Agreement> getAgreement(int id) async {
    final response =
        await _client.get('${ApiConstants.agreements}$id/');
    return Agreement.fromJson(response as Map<String, dynamic>);
  }

  Future<List<AgreementCategory>> getCategories() async {
    final response = await _client.get(ApiConstants.agreementCategories);
    final List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map) {
      list = (response['results'] as List<dynamic>?) ?? [];
    } else {
      list = const [];
    }
    return list
        .map((c) => AgreementCategory.fromJson(c as Map<String, dynamic>))
        .toList();
  }

  Future<Agreement> uploadAgreement({
    required int categoryId,
    required String title,
    required File file,
    required String cooperationType,
    String? description,
    String? keywords,
    String? partners,
    int? agreementTypeId,
    List<int> objectIds = const [],
    List<int> domainIds = const [],
    DateTime? signatureDate,
    String status = 'actif',
    int? partnershipId,
  }) async {
    final bytes = await file.readAsBytes();
    final fileName = file.path.split(Platform.pathSeparator).last;

    final fields = <String, String>{
      'category': categoryId.toString(),
      'title': title,
      'cooperation_type': cooperationType,
      'status': status,
      if (description != null && description.isNotEmpty)
        'description': description,
      if (keywords != null && keywords.isNotEmpty) 'keywords': keywords,
      if (partners != null && partners.isNotEmpty) 'partners': partners,
      if (agreementTypeId != null)
        'agreement_type': agreementTypeId.toString(),
      if (signatureDate != null)
        'signature_date':
            '${signatureDate.year}-${_pad(signatureDate.month)}-${_pad(signatureDate.day)}',
      if (partnershipId != null) 'partnership': partnershipId.toString(),
    };

    // Add list fields as indexed keys (Django REST Framework style)
    for (var i = 0; i < objectIds.length; i++) {
      fields['agreement_objects[$i]'] = objectIds[i].toString();
    }
    for (var i = 0; i < domainIds.length; i++) {
      fields['domains[$i]'] = domainIds[i].toString();
    }

    final response = await _client.uploadFile(
      ApiConstants.agreements,
      bytes: bytes,
      fileName: fileName,
      fieldName: 'file',
      fields: fields,
    );
    return Agreement.fromJson(response as Map<String, dynamic>);
  }

  Future<Agreement> updateAgreement({
    required int id,
    required int categoryId,
    required String title,
    required String cooperationType,
    File? newFile,
    String? description,
    String? keywords,
    String? partners,
    int? agreementTypeId,
    List<int> objectIds = const [],
    List<int> domainIds = const [],
    DateTime? signatureDate,
  }) async {
    final fields = <String, String>{
      'category': categoryId.toString(),
      'title': title,
      'cooperation_type': cooperationType,
      if (description != null && description.isNotEmpty)
        'description': description,
      if (keywords != null && keywords.isNotEmpty) 'keywords': keywords,
      if (partners != null && partners.isNotEmpty) 'partners': partners,
      if (agreementTypeId != null)
        'agreement_type': agreementTypeId.toString(),
      if (signatureDate != null)
        'signature_date':
            '${signatureDate.year}-${_pad(signatureDate.month)}-${_pad(signatureDate.day)}',
    };

    for (var i = 0; i < objectIds.length; i++) {
      fields['agreement_objects[$i]'] = objectIds[i].toString();
    }
    for (var i = 0; i < domainIds.length; i++) {
      fields['domains[$i]'] = domainIds[i].toString();
    }

    if (newFile != null) {
      final bytes = await newFile.readAsBytes();
      final fileName = newFile.path.split(Platform.pathSeparator).last;
      final response = await _client.uploadFile(
        '${ApiConstants.agreements}$id/',
        bytes: bytes,
        fileName: fileName,
        fieldName: 'file',
        fields: fields,
        method: 'PATCH',
      );
      return Agreement.fromJson(response as Map<String, dynamic>);
    } else {
      final body = <String, dynamic>{
        'category': categoryId,
        'title': title,
        'cooperation_type': cooperationType,
        'agreement_objects': objectIds,
        'domains': domainIds,
      };
      if (description != null) body['description'] = description;
      if (keywords != null) body['keywords'] = keywords;
      if (partners != null) body['partners'] = partners;
      if (agreementTypeId != null) body['agreement_type'] = agreementTypeId;
      if (signatureDate != null) {
        body['signature_date'] =
            '${signatureDate.year}-${_pad(signatureDate.month)}-${_pad(signatureDate.day)}';
      }
      final response = await _client.patch(
        '${ApiConstants.agreements}$id/',
        body: body,
      );
      return Agreement.fromJson(response as Map<String, dynamic>);
    }
  }

  String _pad(int n) => n.toString().padLeft(2, '0');
}
