import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

final _plugin = FlutterLocalNotificationsPlugin();

Future<void> initLocalNotifications() async {
  if (!_isSupported) return;
  const settings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    iOS: DarwinInitializationSettings(),
  );
  await _plugin.initialize(settings);
}

Future<void> showLocalNotification({
  required String title,
  required String body,
}) async {
  if (!_isSupported) return;
  const details = NotificationDetails(
    android: AndroidNotificationDetails(
      'uac_notifications',
      'Notifications UAC',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );
  await _plugin.show(
    DateTime.now().millisecondsSinceEpoch % 100000,
    title,
    body,
    details,
  );
}

// Local notifications are supported on mobile only.
// On Windows desktop, real-time badge updates via WebSocket are sufficient.
bool get _isSupported =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;
