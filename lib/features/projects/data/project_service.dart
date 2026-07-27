import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/projects/models/project.dart';
import 'package:uac_app/shared/models/pagination.dart';

class ProjectService {
  const ProjectService(this._client);
  final HttpClient _client;

  Future<PaginatedResponse<Project>> getProjects({
    int page = 1,
    String? status,
    String? search,
  }) async {
    final params = <String, String>{'page': page.toString()};
    if (status != null) params['status'] = status;
    if (search != null && search.isNotEmpty) params['search'] = search;

    final response = await _client.get(
      ApiConstants.projects,
      query: params,
    );
    return PaginatedResponse.fromJson(
      response as Map<String, dynamic>,
      Project.fromJson,
    );
  }

  Future<Project> getProject(String slug) async {
    final response = await _client.get('${ApiConstants.projects}$slug/');
    return Project.fromJson(response as Map<String, dynamic>);
  }

  Future<PaginatedResponse<ProjectActivity>> getActivities({
    int page = 1,
    int? projectId,
  }) async {
    final params = <String, String>{'page': page.toString()};
    if (projectId != null) params['project'] = projectId.toString();

    final response = await _client.get(
      ApiConstants.activities,
      query: params,
    );
    return PaginatedResponse.fromJson(
      response as Map<String, dynamic>,
      ProjectActivity.fromJson,
    );
  }

  Future<Project> createProject(Map<String, dynamic> body) async {
    final response = await _client.post(ApiConstants.projects, body: body);
    return Project.fromJson(response as Map<String, dynamic>);
  }

  Future<Project> updateProject(String slug, Map<String, dynamic> body) async {
    final response =
        await _client.patch('${ApiConstants.projects}$slug/', body: body);
    return Project.fromJson(response as Map<String, dynamic>);
  }

  Future<void> deleteProject(String slug) async {
    await _client.delete('${ApiConstants.projects}$slug/');
  }
}
