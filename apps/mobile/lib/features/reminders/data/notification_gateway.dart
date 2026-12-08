import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// A notification to show at [at] (local wall-clock time).
class ScheduledNotification {
  const ScheduledNotification({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;

  /// Reminder kind name; mapped to a fixed route on tap.
  final String payload;
}

/// Device notifications, behind an interface so widgets and the scheduler
/// are testable without platform channels.
abstract interface class NotificationGateway {
  /// Sets up the plugin. [onTap] receives the payload of a tapped
  /// notification while the app is running.
  Future<void> initialize({required void Function(String? payload) onTap});

  /// Payload of the notification that launched the app, if any.
  Future<String?> launchPayload();

  /// Asks the OS for permission (shows the system prompt when undecided).
  Future<bool> requestPermission();

  /// Current permission; null when the platform cannot tell.
  Future<bool?> permissionGranted();

  /// Cancels every pending reminder and schedules [notifications].
  Future<void> replaceAll(
    List<ScheduledNotification> notifications, {
    required String channelName,
  });

  Future<void> cancelAll();

  /// Opens the OS notification settings for the app.
  Future<void> openSettings();
}

class LocalNotificationGateway implements NotificationGateway {
  LocalNotificationGateway([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _channelId = 'reminders';

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _init;

  @override
  Future<void> initialize({required void Function(String? payload) onTap}) =>
      _init ??= _plugin
          .initialize(
            settings: const InitializationSettings(
              android: AndroidInitializationSettings('@mipmap/ic_launcher'),
              // Permission is requested only when the person opts in.
              iOS: DarwinInitializationSettings(
                requestAlertPermission: false,
                requestBadgePermission: false,
                requestSoundPermission: false,
              ),
            ),
            onDidReceiveNotificationResponse: (r) => onTap(r.payload),
          )
          .then((_) {});

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return details.notificationResponse?.payload;
  }

  @override
  Future<bool> requestPermission() async {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.requestNotificationsPermission() ??
            false;
      case TargetPlatform.iOS:
        return await _plugin
                .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin
                >()
                ?.requestPermissions(alert: true, sound: true) ??
            false;
      default:
        return false;
    }
  }

  @override
  Future<bool?> permissionGranted() async {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.areNotificationsEnabled();
      case TargetPlatform.iOS:
        final options = await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.checkPermissions();
        return options?.isEnabled;
      default:
        return null;
    }
  }

  @override
  Future<void> replaceAll(
    List<ScheduledNotification> notifications, {
    required String channelName,
  }) async {
    await _plugin.cancelAllPendingNotifications();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(_channelId, channelName),
      iOS: const DarwinNotificationDetails(),
    );
    for (final n in notifications) {
      await _plugin.zonedSchedule(
        id: n.id,
        // Absolute instant of the local wall-clock time: correct without
        // loading the tz database (each day is computed with DST in mind).
        scheduledDate: tz.TZDateTime.from(n.at, tz.UTC),
        notificationDetails: details,
        // Reminders do not need exact alarms (no extra permission).
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: n.title,
        body: n.body,
        payload: n.payload,
      );
    }
  }

  @override
  Future<void> cancelAll() => _plugin.cancelAllPendingNotifications();

  @override
  Future<void> openSettings() async {
    await _plugin.openAppNotificationSettings();
  }
}
