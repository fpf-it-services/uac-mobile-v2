class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.messageType,
    required this.content,
    required this.createdAt,
    this.metadata,
  });

  final int id;
  final String messageType;
  final String content;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata;

  bool get isUser => messageType == 'user';
  bool get isAssistant => messageType == 'assistant';
  String? get modelUsed => metadata?['model'] as String?;
  Map<String, dynamic>? get actionResult =>
      metadata?['action_result'] as Map<String, dynamic>?;

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as int? ?? 0,
        messageType: j['message_type']?.toString() ?? 'user',
        content: j['content']?.toString() ?? '',
        createdAt: DateTime.tryParse(j['created_at']?.toString() ?? '') ?? DateTime.now(),
        metadata: j['metadata'] as Map<String, dynamic>?,
      );

  // Temporary local message (no id yet, shown optimistically)
  factory ChatMessage.local({required String content, required bool isUser}) => ChatMessage(
        id: -DateTime.now().millisecondsSinceEpoch,
        messageType: isUser ? 'user' : 'assistant',
        content: content,
        createdAt: DateTime.now(),
      );
}

class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.title,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    required this.messages,
  });

  final int id;
  final String title;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ChatMessage> messages;

  factory ChatConversation.fromJson(Map<String, dynamic> j) => ChatConversation(
        id: j['id'] as int? ?? 0,
        title: j['title']?.toString() ?? 'Conversation',
        isActive: j['is_active'] as bool? ?? true,
        createdAt: DateTime.tryParse(j['created_at']?.toString() ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(j['updated_at']?.toString() ?? '') ?? DateTime.now(),
        messages: ((j['messages'] as List?) ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ChatMessage.fromJson)
            .toList(),
      );
}
