import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/shared/models/user.dart';

class UserAdminService {
  const UserAdminService(this._client);

  final HttpClient _client;

  Future<List<AppUser>> getUsers({String? search, String? role}) async {
    final query = <String, String>{};
    if (search != null && search.isNotEmpty) query['search'] = search;
    if (role != null) query['role'] = role;

    final data = await _client.get(ApiConstants.adminUsers, query: query);
    final raw = data['users'];
    if (raw is! List) return [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(AppUser.fromJson)
        .toList();
  }

  Future<AppUser> createUser(Map<String, dynamic> body) async {
    final data = await _client.post(ApiConstants.adminUsers, body: body);
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<AppUser> updateUser(int id, Map<String, dynamic> body) async {
    final data = await _client.put('${ApiConstants.adminUsers}$id/', body: body);
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<void> deleteUser(int id) async {
    await _client.delete('${ApiConstants.adminUsers}$id/');
  }

  Future<void> sendInvitation(int userId) async {
    await _client.post(ApiConstants.adminSendInvitation, body: {'user_id': userId});
  }

  Future<List<({String name, String slug})>> getEntities() async {
    final data = await _client.get(
      ApiConstants.entities,
      query: {'page_size': '200'},
    );
    final raw = data['results'] ?? data;
    if (raw is! List) return [];
    return raw
        .whereType<Map<String, dynamic>>()
        .where((e) => e['is_active'] != false)
        .map((e) => (
              name: e['name']?.toString() ?? '',
              slug: e['slug']?.toString() ?? '',
            ))
        .toList();
  }
}
