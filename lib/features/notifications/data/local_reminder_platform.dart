import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../app/theme/app_colors.dart';
import '../../autostart/application/auto_start_service.dart';
import '../application/reminder_service.dart';
import '../domain/reminders.dart';

/// [ReminderPlatform] backed by flutter_local_notifications.
///
/// Reminder times are absolute instants, so they are scheduled in UTC: no
/// device time zone lookup is needed and DST changes cannot shift them.
class LocalReminderPlatform implements ReminderPlatform {
  LocalReminderPlatform({this.onCancelAutoStart});

  /// Called when Cancel is tapped while the app is in the foreground.
  final void Function(DateTime slot)? onCancelAutoStart;

  final _plugin = FlutterLocalNotificationsPlugin();
  static const _channel = MethodChannel('com.example.fastise/widget');

  static const _autoStartDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'fastise_autostart',
      'Scheduled fast started',
      channelDescription: 'Sent when a scheduled fast starts, with Cancel.',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_fastise',
      color: AppColors.primary,
      actions: [
        AndroidNotificationAction(
          cancelAutoStartAction,
          'Cancel',
          cancelNotification: true,
        ),
      ],
    ),
  );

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
      onDidReceiveNotificationResponse: (r) {
        final slot = _cancelledSlot(r);
        if (slot != null) onCancelAutoStart?.call(slot);
      },
      onDidReceiveBackgroundNotificationResponse:
          onBackgroundNotificationAction,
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
    // Only pending ones: a notification already shown (e.g. "fast started"
    // with its Cancel button) must stay in the shade.
    final wanted = {for (final r in reminders) r.id};
    for (final p in await _plugin.pendingNotificationRequests()) {
      if (Reminder.isFastiseId(p.id) && !wanted.contains(p.id)) {
        await _plugin.cancel(id: p.id);
      }
    }
    for (final r in reminders) {
      final slot = r.autoStartSlot;
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        payload: slot?.toUtc().toIso8601String(),
        scheduledDate: tz.TZDateTime.from(r.at.toUtc(), tz.UTC),
        notificationDetails: slot == null ? _details : _autoStartDetails,
        // Without the exact-alarm permission Android may delay by minutes;
        // the reminder still arrives.
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}

const cancelAutoStartAction = 'cancel_auto_start';

DateTime? _cancelledSlot(NotificationResponse r) {
  if (r.actionId != cancelAutoStartAction) return null;
  return DateTime.tryParse(r.payload ?? '')?.toLocal();
}

/// Runs in a background isolate when Cancel is tapped and the app is not in
/// the foreground: records the cancellation (the app applies it on next
/// resume) and removes that slot's pending reminders.
@pragma('vm:entry-point')
Future<void> onBackgroundNotificationAction(NotificationResponse r) async {
  final slot = _cancelledSlot(r);
  if (slot == null) return;
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await AutoStartStore.recordCancel(prefs, slot);
  final plugin = FlutterLocalNotificationsPlugin();
  for (var k = 1; k <= 2; k++) {
    await plugin.cancel(id: slotNotificationId(slot, k));
  }
}
