import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'features/autostart/application/auto_start_service.dart';
import 'features/fasting/application/fasting_controller.dart';
import 'features/fasting/data/fasting_repository.dart';
import 'features/insights/application/insights_service.dart';
import 'features/notifications/application/reminder_service.dart';
import 'features/notifications/data/local_reminder_platform.dart';
import 'features/ramadan/application/ramadan_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final controller = FastingController(repository: FastingRepository(prefs));
  final autoStart = AutoStartService(prefs: prefs);
  final ramadan = RamadanService(prefs: prefs);
  // First, so a scheduled fast that started while the app was closed is
  // recorded before reminders are worked out. Ramadan supplies imsak and
  // maghrib for imsak-based schedules.
  autoStart.attach(controller);
  ramadan.attach(controller, autoStart);
  final reminders = ReminderService(
    prefs: prefs,
    platform: LocalReminderPlatform(onCancelAutoStart: autoStart.cancelSlot),
  );
  // Not awaited: the first frame must not wait on the notification plugin.
  unawaited(
    reminders.attach(controller, autoStart: autoStart, ramadan: ramadan),
  );
  runApp(
    FastiseApp(
      controller: controller,
      reminders: reminders,
      autoStart: autoStart,
      ramadan: ramadan,
      insights: InsightsService(prefs: prefs),
      showLaunchFlow: true,
      enableAmbientLoop: true,
    ),
  );
}
