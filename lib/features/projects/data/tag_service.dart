import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/projects/models/tag.dart';

class TagService {
  const TagService(this._client);

  final HttpClient _client;

  Future<List<Tag>> getTags() async {
    final response = await _client.get(ApiConstants.tags);
    final List<dynamic> results = response is Map ? (response['results'] ?? []) : response as List;
    return results.map((json) => Tag.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<Tag> createTag(Map<String, dynamic> data) async {
    final response = await _client.post(ApiConstants.tags, body: data);
    return Tag.fromJson(response as Map<String, dynamic>);
  }

  Future<Tag> updateTag(int id, Map<String, dynamic> data) async {
    final response = await _client.patch('${ApiConstants.tags}$id/', body: data);
    return Tag.fromJson(response as Map<String, dynamic>);
  }

  Future<void> deleteTag(int id) async {
    await _client.delete('${ApiConstants.tags}$id/');
  }
}
