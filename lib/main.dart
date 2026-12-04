import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'features/fasting/application/fasting_controller.dart';
import 'features/fasting/data/fasting_repository.dart';
import 'features/notifications/application/reminder_service.dart';
import 'features/notifications/data/local_reminder_platform.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final controller = FastingController(repository: FastingRepository(prefs));
  final reminders = ReminderService(
    prefs: prefs,
    platform: LocalReminderPlatform(),
  );
  // Not awaited: the first frame must not wait on the notification plugin.
  unawaited(reminders.attach(controller));
  runApp(
    FastiseApp(
      controller: controller,
      reminders: reminders,
      showLaunchFlow: true,
    ),
  );
}
