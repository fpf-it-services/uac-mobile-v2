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

  // ── Activities ─────────────────────────────────────────────────────────────

  Future<ProjectActivity> createActivity(Map<String, dynamic> body) async {
    final response = await _client.post(ApiConstants.activities, body: body);
    return ProjectActivity.fromJson(response as Map<String, dynamic>);
  }

  Future<ProjectActivity> updateActivity(int id, Map<String, dynamic> body) async {
    final response = await _client.patch('${ApiConstants.activities}$id/', body: body);
    return ProjectActivity.fromJson(response as Map<String, dynamic>);
  }

  Future<void> deleteActivity(int id) async {
    await _client.delete('${ApiConstants.activities}$id/');
  }

  // ── Comments ───────────────────────────────────────────────────────────────

  Future<ProjectComment> addProjectComment(int projectId, String content) async {
    final response = await _client.post(
      ApiConstants.comments,
      body: {'project': projectId, 'content': content},
    );
    return ProjectComment.fromJson(response as Map<String, dynamic>);
  }

  Future<ProjectComment> addActivityComment(int activityId, String content) async {
    final response = await _client.post(
      '${ApiConstants.activities}$activityId/add_comment/',
      body: {'content': content},
    );
    return ProjectComment.fromJson(response as Map<String, dynamic>);
  }

  // ── Files ──────────────────────────────────────────────────────────────────

  Future<ProjectFile> uploadProjectFile(
    String slug, {
    required List<int> bytes,
    required String filename,
    String? name,
  }) async {
    final response = await _client.uploadFile(
      '${ApiConstants.projects}$slug/upload-file/',
      bytes: bytes,
      fileName: filename,
      fieldName: 'file',
      fields: {'name': name ?? filename},
    );
    return ProjectFile.fromJson(response as Map<String, dynamic>);
  }

  // ── Members ────────────────────────────────────────────────────────────────

  Future<void> addMember(String slug, int userId) async {
    await _client.post(
      '${ApiConstants.projects}$slug/add_member/',
      body: {'user_id': userId},
    );
  }

  Future<void> addExternalMember(String slug, String name, String email) async {
    await _client.post(
      '${ApiConstants.projects}$slug/add_member/',
      body: {'name': name, 'email': email},
    );
  }

  Future<void> removeMember(String slug, int userId) async {
    await _client.post(
      '${ApiConstants.projects}$slug/remove_member/',
      body: {'user_id': userId},
    );
  }

  // ── Users search ───────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    final response = await _client.get(
      ApiConstants.adminUsers,
      query: {'search': query, 'page_size': '20'},
    );
    if (response is Map && response['results'] is List) {
      return List<Map<String, dynamic>>.from(response['results']);
    }
    if (response is List) {
      return List<Map<String, dynamic>>.from(response);
    }
    return [];
  }
}
