import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Daily "log your spending" nudge. An interface so tests can fake it.
abstract class ReminderGate {
  /// Asks Android for permission to show notifications. True if allowed.
  Future<bool> requestPermission();

  /// Schedules (or replaces) the daily reminder at the given local time.
  Future<void> scheduleDaily(int hour, int minute);

  Future<void> cancel();

  /// Shows one straight away so you can see what it looks like.
  Future<void> showNow();
}

class DeviceReminders implements ReminderGate {
  static const _id = 7001;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    _ready = true;
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'daily_reminder',
      'Daily reminder',
      channelDescription: 'A gentle nudge to log your spending',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
  );

  @override
  Future<bool> requestPermission() async {
    try {
      await _init();
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> scheduleDaily(int hour, int minute) async {
    await _init();
    final now = DateTime.now();
    var next = DateTime(now.year, now.month, now.day, hour, minute);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    // Scheduled as a fixed UTC time-of-day, so no timezone database lookup of
    // the phone is needed. The app re-schedules on every launch, which keeps it
    // right when daylight saving changes.
    final when = tz.TZDateTime.from(next.toUtc(), tz.UTC);
    await _plugin.zonedSchedule(
      id: _id,
      scheduledDate: when,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: 'Pennyfox misses you',
      body: 'Anything to log today? It takes five seconds.',
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _plugin.cancel(id: _id);
  }

  @override
  Future<void> showNow() async {
    await _init();
    await _plugin.show(id: _id + 1, title: 'Pennyfox misses you', body: 'Anything to log today? It takes five seconds.', notificationDetails: _details);
  }
}
