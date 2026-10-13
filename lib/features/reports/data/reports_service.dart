import 'dart:io';

import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/reports/models/annual_report.dart';
import 'package:uac_app/shared/models/pagination.dart';

class ReportsService {
  const ReportsService(this._client);
  final HttpClient _client;

  Future<PaginatedResponse<AnnualReport>> getReports({
    int page = 1,
    int? year,
  }) async {
    final params = <String, String>{'page': page.toString()};
    if (year != null) params['year'] = year.toString();
    final response =
        await _client.get(ApiConstants.annualReports, query: params);
    return PaginatedResponse.fromJson(
      response as Map<String, dynamic>,
      AnnualReport.fromJson,
    );
  }

  Future<List<int>> getAvailableYears(int projectId) async {
    final response = await _client.get(
      '${ApiConstants.annualReports}available-years/',
      query: {'project': projectId.toString()},
    );
    final data = response as Map<String, dynamic>;
    return (data['available_years'] as List<dynamic>).map((y) => y as int).toList();
  }

  Future<AnnualReport> createReport({
    required int projectId,
    required int year,
    required String description,
    File? file,
  }) async {
    if (file != null) {
      final bytes = await file.readAsBytes();
      final fileName = file.path.split(Platform.pathSeparator).last;
      final fields = <String, String>{
        'project': projectId.toString(),
        'year': year.toString(),
        'description': description,
      };
      final response = await _client.uploadFile(
        ApiConstants.annualReports,
        bytes: bytes,
        fileName: fileName,
        fieldName: 'file',
        fields: fields,
      );
      return AnnualReport.fromJson(response as Map<String, dynamic>);
    } else {
      final response = await _client.post(ApiConstants.annualReports, body: {
        'project': projectId,
        'year': year,
        'description': description,
      });
      return AnnualReport.fromJson(response as Map<String, dynamic>);
    }
  }
}
