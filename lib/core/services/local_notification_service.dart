import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:local_notifier/local_notifier.dart';

final _plugin = FlutterLocalNotificationsPlugin();

Future<void> initLocalNotifications() async {
  if (defaultTargetPlatform == TargetPlatform.windows) {
    await localNotifier.setup(appName: 'UAC PartnerHub');
    return;
  }
  if (!_isDesktopOrMobile) return;
  const settings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    iOS: DarwinInitializationSettings(),
    macOS: DarwinInitializationSettings(),
  );
  await _plugin.initialize(settings);
}

Future<void> showLocalNotification({
  required String title,
  required String body,
}) async {
  if (defaultTargetPlatform == TargetPlatform.windows) {
    final notification = LocalNotification(title: title, body: body);
    await localNotifier.notify(notification);
    return;
  }
  if (!_isDesktopOrMobile) return;
  const details = NotificationDetails(
    android: AndroidNotificationDetails(
      'uac_notifications',
      'Notifications UAC',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
    macOS: DarwinNotificationDetails(),
  );
  await _plugin.show(
    DateTime.now().millisecondsSinceEpoch % 100000,
    title,
    body,
    details,
  );
}

bool get _isDesktopOrMobile =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS ||
    defaultTargetPlatform == TargetPlatform.macOS;
