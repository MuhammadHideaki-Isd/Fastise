import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../app/theme/app_colors.dart';
import '../application/reminder_service.dart';
import '../domain/reminders.dart';

/// [ReminderPlatform] backed by flutter_local_notifications.
///
/// Reminder times are absolute instants, so they are scheduled in UTC: no
/// device time zone lookup is needed and DST changes cannot shift them.
class LocalReminderPlatform implements ReminderPlatform {
  final _plugin = FlutterLocalNotificationsPlugin();
  static const _channel = MethodChannel('com.example.fastise/widget');

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'fastise_reminders',
      'Fasting reminders',
      channelDescription: 'Fast ending, target reached, eating window closing.',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_fastise',
      color: AppColors.primary,
    ),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> init() async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_fastise'),
      ),
    );
  }

  @override
  Future<ReminderPermissions> permissions() async {
    final android = _android;
    if (android == null) {
      return const ReminderPermissions(notifications: true, exact: true);
    }
    return ReminderPermissions(
      notifications: await android.areNotificationsEnabled() ?? false,
      exact: await android.canScheduleExactNotifications() ?? false,
    );
  }

  @override
  Future<void> requestNotifications() async {
    await _android?.requestNotificationsPermission();
  }

  @override
  Future<void> requestExactAlarms() async {
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<void> openNotificationSettings() async {
    await _channel.invokeMethod<bool>('openNotificationSettings');
  }

  @override
  Future<void> replace(List<Reminder> reminders, {required bool exact}) async {
    for (final kind in ReminderKind.values) {
      await _plugin.cancel(id: 100 + kind.index);
    }
    for (final r in reminders) {
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        scheduledDate: tz.TZDateTime.from(r.at.toUtc(), tz.UTC),
        notificationDetails: _details,
        // Without the exact-alarm permission Android may delay by minutes;
        // the reminder still arrives.
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
