import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/ai_chat/data/ai_chat_service.dart';
import 'package:uac_app/features/ai_chat/models/chat_models.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

// ─── Service provider ────────────────────────────────────────────────────────

final aiChatServiceProvider = Provider<AiChatService>(
  (ref) => AiChatService(ref.read(httpClientProvider)),
);

// ─── State ───────────────────────────────────────────────────────────────────

class ChatState {
  const ChatState({
    this.conversation,
    this.messages = const [],
    this.isSending = false,
    this.error,
  });

  final ChatConversation? conversation;
  final List<ChatMessage> messages;
  final bool isSending;
  final String? error;

  ChatState copyWith({
    ChatConversation? conversation,
    List<ChatMessage>? messages,
    bool? isSending,
    String? error,
    bool clearError = false,
    bool clearConversation = false,
  }) =>
      ChatState(
        conversation: clearConversation ? null : (conversation ?? this.conversation),
        messages: messages ?? this.messages,
        isSending: isSending ?? this.isSending,
        error: clearError ? null : (error ?? this.error),
      );
}

// ─── Notifier ────────────────────────────────────────────────────────────────

class AiChatNotifier extends StateNotifier<ChatState> {
  AiChatNotifier(this._service) : super(const ChatState());

  final AiChatService _service;

  Future<void> sendMessage(String message, {bool requiresAuth = false}) async {
    if (message.trim().isEmpty) return;

    // Optimistically add user message
    final optimisticUser = ChatMessage.local(content: message, isUser: true);
    state = state.copyWith(
      messages: [...state.messages, optimisticUser],
      isSending: true,
      clearError: true,
    );

    try {
      final res = await _service.sendMessage(
        message,
        conversationId: state.conversation?.id,
      );

      final data = res['data'] as Map<String, dynamic>? ?? res;
      final conversation = ChatConversation.fromJson(
        data['conversation'] as Map<String, dynamic>,
      );
      final assistantMessage = ChatMessage.fromJson(
        data['assistant_message'] as Map<String, dynamic>,
      );
      final userMessage = ChatMessage.fromJson(
        data['user_message'] as Map<String, dynamic>,
      );

      // Replace optimistic user msg + add assistant response
      final updated = [
        ...state.messages.where((m) => m.id != optimisticUser.id),
        userMessage,
        assistantMessage,
      ];

      state = state.copyWith(
        conversation: conversation,
        messages: updated,
        isSending: false,
      );
    } catch (e) {
      // Remove optimistic message on error
      state = state.copyWith(
        messages: state.messages.where((m) => m.id != optimisticUser.id).toList(),
        isSending: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> newConversation() async {
    if (state.conversation != null) {
      try {
        await _service.clearConversation(state.conversation!.id);
      } catch (_) {}
    }
    state = const ChatState();
  }

  void clearError() => state = state.copyWith(clearError: true);
}

// ─── Provider ────────────────────────────────────────────────────────────────

final aiChatProvider = StateNotifierProvider.autoDispose<AiChatNotifier, ChatState>(
  (ref) => AiChatNotifier(ref.read(aiChatServiceProvider)),
);
