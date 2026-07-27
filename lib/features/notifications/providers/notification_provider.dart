import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/notifications/data/notification_service.dart';
import 'package:uac_app/features/notifications/data/notification_ws_service.dart';
import 'package:uac_app/features/notifications/models/notification.dart';
import 'package:uac_app/shared/models/pagination.dart';

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(ref.watch(httpClientProvider)),
);

final notificationsProvider =
    AsyncNotifierProvider<NotificationsNotifier, PaginatedResponse<AppNotification>>(
  NotificationsNotifier.new,
);

class NotificationsNotifier
    extends AsyncNotifier<PaginatedResponse<AppNotification>> {
  @override
  Future<PaginatedResponse<AppNotification>> build() =>
      ref.read(notificationServiceProvider).getNotifications();

  Future<void> markAsRead(int id) async {
    await ref.read(notificationServiceProvider).markAsRead(id);
    state = state.whenData(
      (page) => PaginatedResponse(
        count: page.count,
        next: page.next,
        previous: page.previous,
        results: page.results.map((n) => n.id == id ? n.copyWith(isRead: true) : n).toList(),
      ),
    );
    ref.invalidate(unreadCountProvider);
  }

  Future<void> markAllAsRead() async {
    await ref.read(notificationServiceProvider).markAllAsRead();
    state = state.whenData(
      (page) => PaginatedResponse(
        count: page.count,
        next: page.next,
        previous: page.previous,
        results: page.results.map((n) => n.copyWith(isRead: true)).toList(),
      ),
    );
    ref.invalidate(unreadCountProvider);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
        () => ref.read(notificationServiceProvider).getNotifications());
  }
}

final unreadCountProvider = FutureProvider<int>(
  (ref) => ref.read(notificationServiceProvider).getUnreadCount(),
);

final notificationPreferencesProvider =
    FutureProvider.autoDispose<Map<String, bool>>(
  (ref) => ref.read(notificationServiceProvider).getPreferences(),
);

// ─── WebSocket ──────────────────────────────────────────────────────────────

final notificationWsServiceProvider = Provider<NotificationWsService?>((ref) {
  final authState = ref.watch(authProvider).valueOrNull;
  if (!(authState?.isAuthenticated ?? false) || authState?.accessToken == null) {
    return null;
  }
  final service = NotificationWsService(authState!.accessToken!);
  ref.onDispose(service.dispose);
  return service;
});

final wsNotificationEventProvider = StreamProvider<Map<String, dynamic>>((ref) {
  final service = ref.watch(notificationWsServiceProvider);
  if (service == null) return Stream<Map<String, dynamic>>.empty();
  return service.events;
});
