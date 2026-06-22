// lib/services/fln_reminder_notifier.dart
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_notifier.dart';

/// Real [ReminderNotifier] backed by flutter_local_notifications. For a relative
/// "now + delay" schedule, the timezone database defaulting to UTC is fine —
/// the scheduled instant is absolute, not wall-clock.
class FlnReminderNotifier implements ReminderNotifier {
  FlnReminderNotifier(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static const _channelId = 'reminders';
  static const _channelName = 'Reminders';
  static const _categoryId = 'reminders';

  /// Called with the tapped action id (empty for a body tap) and the payload.
  void Function(String actionId, String payload)? onTap;

  Future<void> init() async {
    tzdata.initializeTimeZones();
    final settings = InitializationSettings(
      android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
        notificationCategories: [
          DarwinNotificationCategory(
            _categoryId,
            actions: [
              DarwinNotificationAction.plain('resume', 'Resume'),
              DarwinNotificationAction.plain('capture', 'Capture'),
            ],
          ),
        ],
      ),
    );
    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) onTap?.call(response.actionId ?? '', payload);
      },
    );

    // Cold start: app launched by tapping a reminder (or one of its actions).
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final payload = launch?.notificationResponse?.payload;
    if (launch?.didNotificationLaunchApp == true && payload != null) {
      onTap?.call(launch?.notificationResponse?.actionId ?? '', payload);
    }
  }

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required Duration delay,
    required String payload,
    List<NotificationAction> actions = const [],
  }) {
    final when = tz.TZDateTime.now(tz.local).add(delay);
    return _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.high,
          priority: Priority.high,
          actions: [
            for (final a in actions) AndroidNotificationAction(a.id, a.title),
          ],
        ),
        iOS: const DarwinNotificationDetails(categoryIdentifier: _categoryId),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id);

  @override
  Future<bool> requestPermission() async {
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return false;
  }

  @override
  Future<bool> hasPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.areNotificationsEnabled() ?? false;
    }
    // iOS has no simple synchronous check here; treat as permitted and let the
    // OS drop the notification if the user revoked it.
    return true;
  }
}
