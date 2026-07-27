import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/notifications/models/notification.dart';
import 'package:uac_app/shared/models/pagination.dart';

class NotificationService {
  const NotificationService(this._client);
  final HttpClient _client;

  Future<PaginatedResponse<AppNotification>> getNotifications({
    int page = 1,
    bool? isRead,
  }) async {
    final params = <String, String>{'page': page.toString()};
    if (isRead != null) params['is_read'] = isRead.toString();

    final response = await _client.get(
      ApiConstants.notifications,
      query: params,
    );
    return PaginatedResponse.fromJson(
      response as Map<String, dynamic>,
      AppNotification.fromJson,
    );
  }

  Future<void> markAsRead(int id) async {
    await _client.patch('${ApiConstants.notifications}$id/', body: {'is_read': true});
  }

  Future<void> markAllAsRead() async {
    await _client.post('${ApiConstants.notifications}mark_all_read/');
  }

  Future<int> getUnreadCount() async {
    final response = await _client.get(ApiConstants.notifications, query: {'is_read': 'false', 'page_size': '1'});
    final data = response as Map<String, dynamic>;
    return data['count'] as int? ?? 0;
  }

  static const _prefFields = {
    'enable_in_app', 'enable_email',
    'member_added_email', 'activity_assigned_email',
    'comment_email', 'deadline_email',
  };

  Future<Map<String, bool>> getPreferences() async {
    final response = await _client.get(ApiConstants.notificationPreferences);
    final data = response as Map<String, dynamic>;
    return {for (final k in _prefFields) k: data[k] as bool? ?? true};
  }

  Future<void> updatePreferences(Map<String, bool> preferences) async {
    await _client.patch(
      ApiConstants.updateNotificationPreferences,
      body: {for (final k in _prefFields) if (preferences.containsKey(k)) k: preferences[k]},
    );
  }
}
