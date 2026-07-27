import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/ai_chat/models/chat_models.dart';

class AiChatService {
  const AiChatService(this._client);
  final HttpClient _client;

  Future<Map<String, dynamic>> sendMessage(
    String message, {
    int? conversationId,
  }) async {
    final body = <String, dynamic>{'message': message};
    if (conversationId != null) body['conversation_id'] = conversationId;
    return await _client.post('${ApiConstants.aiConversations}send-message/', body: body);
  }

  Future<List<ChatConversation>> getConversations() async {
    final res = await _client.get(ApiConstants.aiConversations);
    final list = res is List ? res : (res['results'] ?? []) as List;
    return list.whereType<Map<String, dynamic>>().map(ChatConversation.fromJson).toList();
  }

  Future<ChatConversation> getConversation(int id) async {
    final res = await _client.get('${ApiConstants.aiConversations}$id/');
    return ChatConversation.fromJson(res as Map<String, dynamic>);
  }

  Future<void> clearConversation(int id) async {
    await _client.post('${ApiConstants.aiConversations}$id/clear/', body: {});
  }

  Future<void> deleteConversation(int id) async {
    await _client.delete('${ApiConstants.aiConversations}$id/');
  }
}
