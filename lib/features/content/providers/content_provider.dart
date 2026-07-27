import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/public_space/providers/public_scope_provider.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

// Service
class ContentService {
  final HttpClient _client;
  ContentService(this._client);

  Future<List<Map<String, dynamic>>> getTestimonials(String scope) async {
    final response = await _client.get('${ApiConstants.testimonials}?scope=$scope', auth: false);
    if (response is Map<String, dynamic> && response['results'] is List) {
      return List<Map<String, dynamic>>.from(response['results']);
    } else if (response is List) {
      return List<Map<String, dynamic>>.from(response);
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> getSuccessStories(String scope) async {
    final response = await _client.get('${ApiConstants.successStories}?scope=$scope', auth: false);
    if (response is Map<String, dynamic> && response['results'] is List) {
      return List<Map<String, dynamic>>.from(response['results']);
    } else if (response is List) {
      return List<Map<String, dynamic>>.from(response);
    }
    return [];
  }

  // --- Admin CRUD Testimonials ---

  Future<List<Map<String, dynamic>>> listTestimonials() async {
    final response = await _client.get(ApiConstants.testimonials);
    if (response is Map<String, dynamic> && response['results'] is List) {
      return List<Map<String, dynamic>>.from(response['results']);
    } else if (response is List) {
      return List<Map<String, dynamic>>.from(response);
    }
    return [];
  }

  Future<Map<String, dynamic>> createTestimonial(Map<String, dynamic> data) async {
    final response = await _client.post(ApiConstants.testimonials, body: data);
    return response as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateTestimonial(int id, Map<String, dynamic> data) async {
    final response = await _client.patch('${ApiConstants.testimonials}$id/', body: data);
    return response as Map<String, dynamic>;
  }

  Future<void> deleteTestimonial(int id) async {
    await _client.delete('${ApiConstants.testimonials}$id/');
  }

  // --- Admin CRUD Success Stories ---

  Future<List<Map<String, dynamic>>> listSuccessStories() async {
    final response = await _client.get(ApiConstants.successStories);
    if (response is Map<String, dynamic> && response['results'] is List) {
      return List<Map<String, dynamic>>.from(response['results']);
    } else if (response is List) {
      return List<Map<String, dynamic>>.from(response);
    }
    return [];
  }

  Future<Map<String, dynamic>> createSuccessStory(Map<String, dynamic> data) async {
    final response = await _client.post(ApiConstants.successStories, body: data);
    return response as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateSuccessStory(int id, Map<String, dynamic> data) async {
    final response = await _client.patch('${ApiConstants.successStories}$id/', body: data);
    return response as Map<String, dynamic>;
  }

  Future<void> deleteSuccessStory(int id) async {
    await _client.delete('${ApiConstants.successStories}$id/');
  }
}

// Provider
final contentServiceProvider = Provider<ContentService>((ref) {
  return ContentService(ref.watch(httpClientProvider));
});

final publicTestimonialsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final scope = ref.watch(publicScopeProvider).name;
  return ref.read(contentServiceProvider).getTestimonials(scope);
});

final publicSuccessStoriesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final scope = ref.watch(publicScopeProvider).name;
  return ref.read(contentServiceProvider).getSuccessStories(scope);
});
