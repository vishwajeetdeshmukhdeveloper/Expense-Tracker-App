import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;

/// Manages all local notifications for the app
class NotificationService {
  static const String _dailyReminderChannelId = 'daily_reminder';
  static const String _budgetAlertChannelId = 'budget_alert';

  /// Initialize notification plugin
  static Future<void> initialize(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    tzdata.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await plugin.initialize(initSettings);
  }

  /// Schedule daily reminder notification at specified time
  static Future<void> scheduleDailyReminder(
    FlutterLocalNotificationsPlugin plugin, {
    int hour = 20,
    int minute = 0,
  }) async {
    await plugin.zonedSchedule(
      1,
      '💰 Expense Reminder',
      "Don't forget to log your expenses for today!",
      _nextInstanceOfTime(hour, minute),
      NotificationDetails(
        android: AndroidNotificationDetails(
          _dailyReminderChannelId,
          'Daily Reminders',
          channelDescription: 'Daily reminders to log expenses',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Show immediate budget alert notification
  static Future<void> showBudgetAlert(
    FlutterLocalNotificationsPlugin plugin, {
    required String categoryName,
    required double percentage,
  }) async {
    final isExceeded = percentage >= 1.0;
    final title = isExceeded ? '🚨 Budget Exceeded!' : '⚠️ Budget Warning';
    final body = isExceeded
        ? 'You\'ve exceeded your $categoryName budget!'
        : 'You\'ve used ${(percentage * 100).toInt()}% of your $categoryName budget.';

    await plugin.show(
      2,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _budgetAlertChannelId,
          'Budget Alerts',
          channelDescription: 'Budget limit notifications',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: isExceeded
              ? const Color(0xFFEF4444)
              : const Color(0xFFF97316),
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  /// Cancel daily reminder
  static Future<void> cancelDailyReminder(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    await plugin.cancel(1);
  }

  /// Cancel all notifications
  static Future<void> cancelAll(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    await plugin.cancelAll();
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }
}
