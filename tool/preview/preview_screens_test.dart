// Renders every screen with sample data and saves PNGs next to this file.
//
//   flutter test tool/preview --update-goldens
//
// Output: tool/preview/screens/*.png. Kept out of test/ so a normal
// `flutter test` never compares or rewrites these images.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fastise/app/app.dart';
import 'package:fastise/features/autostart/application/auto_start_service.dart';
import 'package:fastise/features/autostart/domain/auto_start.dart';
import 'package:fastise/features/autostart/presentation/auto_start_screen.dart';
import 'package:fastise/features/fasting/application/fasting_controller.dart';
import 'package:fastise/features/fasting/domain/fasting_plan.dart';
import 'package:fastise/features/fasting/presentation/edit_session_screen.dart';
import 'package:fastise/features/fasting/presentation/plan_selection_screen.dart';
import 'package:fastise/features/fasting/presentation/session_summary_screen.dart';
import 'package:fastise/features/insights/application/insights_service.dart';
import 'package:fastise/features/insights/presentation/month_screen.dart';
import 'package:fastise/features/insights/presentation/weight_screen.dart';
import 'package:fastise/features/notifications/application/reminder_service.dart';
import 'package:fastise/features/notifications/domain/reminders.dart';
import 'package:fastise/features/notifications/presentation/notification_settings_screen.dart';
import 'package:fastise/features/ramadan/application/ramadan_service.dart';
import 'package:fastise/features/ramadan/domain/cities.dart';
import 'package:fastise/features/ramadan/presentation/ramadan_screen.dart';

class _NoopPlatform implements ReminderPlatform {
  @override
  Future<void> init() async {}
  @override
  Future<ReminderPermissions> permissions() async =>
      const ReminderPermissions(notifications: true, exact: true);
  @override
  Future<void> requestNotifications() async {}
  @override
  Future<void> requestExactAlarms() async {}
  @override
  Future<void> openNotificationSettings() async {}
  @override
  Future<void> replace(List<Reminder> reminders, {required bool exact}) async {}
}

/// Tests draw text with a blocky stand-in font; load the real ones so the
/// previews are readable.
Future<void> _loadFonts() async {
  for (final family in ['Sora', 'DMSans']) {
    final loader = FontLoader(family);
    for (final w in [400, 500, 600, 700]) {
      loader.addFont(rootBundle.load('assets/fonts/$family-$w.ttf'));
    }
    await loader.load();
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
      await loader.load();
    }
  }
}

void main() {
  testWidgets('render all screens with sample data', (tester) async {
    await tester.runAsync(_loadFonts);
    SharedPreferences.setMockInitialValues({});
    final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;

    // "Today" is fixed so the images do not depend on when they are made.
    var now = DateTime(2026, 3, 12, 14);
    final controller = FastingController(clock: () => now);

    // 3 weeks of history, the last one ending at noon today: a fast most evenings, varied lengths.
    final start = DateTime(2026, 2, 19, 20);
    const hours = [
      16, 14, 18, 16, 20, 15, 16, 17, 12, 16, 18, 16, 14, 16, 15, 17, 16, 13,
      18, 16, 16, //
    ];
    for (var i = 0; i < hours.length; i++) {
      now = start.add(Duration(days: i));
      controller.startFasting();
      now = now.add(Duration(hours: hours[i], minutes: i % 3 * 10));
      controller.endFasting();
    }
    controller.selectPlan(FastingPlan.presets[1]);
    now = DateTime(2026, 3, 12, 14);
    for (var i = 0; i < 5; i++) {
      controller.addWater(250);
    }

    final insights = InsightsService(prefs: prefs);
    await tester.runAsync(() async {
      await insights.setWeightEnabled(true);
      await insights.setHeight(170);
      await insights.setTarget(65);
      for (var i = 0; i < 10; i++) {
        await insights.addEntry(
          DateTime(2026, 2, 20).add(Duration(days: i * 2)),
          72.4 - i * 0.5,
        );
      }
      for (final d in [13, 14, 16, 17, 19, 20, 23]) {
        await insights.togglePlanned(DateTime(2026, 3, d));
      }
    });

    final ramadan = RamadanService(prefs: prefs);
    final autoStart = AutoStartService(prefs: prefs);
    final reminders = ReminderService(prefs: prefs, platform: _NoopPlatform());
    await tester.runAsync(() async {
      await ramadan.update(
        RamadanSettings(
          ramadanMode: true,
          cityId: indonesianCities.first.id,
          sunnahReminders: true,
        ),
      );
      await autoStart.updateSchedule(
        const AutoStartSchedule(
          enabled: true,
          minuteOfDay: 20 * 60,
          weekdays: {1, 2, 3, 4, 5},
        ),
      );
    });

    final repaintKey = GlobalKey();
    Future<void> shot(String name, {Size size = const Size(411, 891)}) async {
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await expectLater(
        find.byKey(repaintKey),
        matchesGoldenFile('screens/$name.png'),
      );
    }

    addTearDown(tester.view.reset);

    Widget app() => RepaintBoundary(
      key: repaintKey,
      child: FastiseApp(
        controller: controller,
        insights: insights,
        ramadan: ramadan,
        autoStart: autoStart,
        reminders: reminders,
      ),
    );

    // --- first launch: splash + onboarding guide ---
    final fresh = FastingController(clock: () => now);
    await tester.pumpWidget(
      RepaintBoundary(
        key: repaintKey,
        child: FastiseApp(
          controller: fresh,
          insights: insights,
          showLaunchFlow: true,
          splashDuration: const Duration(milliseconds: 600),
        ),
      ),
    );
    await shot('01_splash');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 400));
    await shot('02_onboarding_1_timer');
    var n = 3;
    for (final name in ['privacy', 'weight_target', 'plan']) {
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      if (name == 'weight_target') {
        // Show the step with the switch on and values entered.
        await tester.tap(find.byType(Switch));
        await tester.pump();
        await tester.enterText(find.byType(TextField).at(0), '170');
        await tester.enterText(find.byType(TextField).at(1), '65');
        await tester.pump();
      }
      await shot('0${n}_onboarding_${n - 1}_$name');
      n++;
    }

    // --- main app, idle, with history ---
    await tester.pumpWidget(app());
    await shot('10_home_idle', size: const Size(411, 1850));
    var t = 1;
    for (final tab in ['Progress', 'History', 'Profile']) {
      await tester.tap(find.text(tab));
      final tall = tab == 'Progress'
          ? 891.0
          : (tab == 'Profile' ? 1900.0 : 2200.0);
      await shot('1${t++}_${tab.toLowerCase()}', size: Size(411, tall));
      if (tab == 'Progress') {
        await tester.tap(find.text('30 days'));
        await shot('11b_progress_30_days', size: const Size(411, 891));
        await tester.tap(find.text('7 days'));
        await tester.pump(const Duration(milliseconds: 400));
      }
      if (tab == 'History') {
        await tester.tap(find.byIcon(Icons.chevron_right_rounded).first);
        await tester.pump(const Duration(milliseconds: 500));
        await shot('12b_session_detail_sheet', size: const Size(411, 891));
        await tester.tapAt(const Offset(200, 30)); // dismiss the sheet
        await tester.pump(const Duration(milliseconds: 500));
        tester.view.physicalSize = const Size(411, 2200) * 2;
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    // --- pushed screens ---
    Future<void> push(String name, Widget screen, {Size? size}) async {
      final nav = Navigator.of(tester.element(find.byType(Scaffold).first));
      nav.push(MaterialPageRoute<void>(builder: (_) => screen));
      await tester.pump();
      await shot(name, size: size ?? const Size(411, 891));
      nav.pop();
      await tester.pump(const Duration(milliseconds: 500));
    }

    await push('20_plan_selection', const PlanSelectionScreen());
    // Custom plan editor: open the plan screen and select the custom tile.
    {
      final nav = Navigator.of(tester.element(find.byType(Scaffold).first));
      nav.push(
        MaterialPageRoute<void>(builder: (_) => const PlanSelectionScreen()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.textContaining('Custom').first);
      await shot('20b_custom_plan_editor');
      nav.pop();
      await tester.pump(const Duration(milliseconds: 500));
    }
    await push(
      '21_session_summary',
      SessionSummaryScreen(session: controller.sessions.last),
    );
    await push(
      '22_edit_session',
      EditSessionScreen(session: controller.sessions.last),
    );
    await push('23_month', const MonthScreen());
    await push('24_weight', const WeightScreen(), size: const Size(411, 1500));
    await push(
      '25_ramadan',
      const RamadanScreen(),
      size: const Size(411, 1500),
    );
    await push(
      '25b_city_picker',
      CityPickerScreen(selected: indonesianCities.first.id),
    );
    await push('26_auto_start', const AutoStartScreen());
    await push('27_notification_settings', const NotificationSettingsScreen());

    // --- a fast in progress ---
    tester.view.physicalSize = const Size(411, 1850) * 2;
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Home'));
    await tester.pump();
    controller.startFasting();
    now = now.add(const Duration(hours: 9, minutes: 40));
    await tester.pump(const Duration(seconds: 1));
    await shot('30_home_fasting', size: const Size(411, 1850));
    await push('31_edit_running_session', const EditSessionScreen());

    // End-fast confirmation.
    await tester.tap(find.text('End Fasting'));
    await tester.pump(const Duration(milliseconds: 500));
    await shot('32_end_fast_confirm', size: const Size(411, 1850));
    await tester.tap(find.text('Keep fasting'));
    await tester.pump(const Duration(milliseconds: 500));

    // Seven hours later the 16 h target has passed (a new day, so water
    // starts again).
    now = now.add(const Duration(hours: 7));
    for (var i = 0; i < 3; i++) {
      controller.addWater(250);
    }
    await tester.pump(const Duration(seconds: 1));
    await shot('33_home_target_reached', size: const Size(411, 1850));

    // Reminders switched off.
    await tester.runAsync(
      () => reminders.updateSettings(
        const ReminderSettings(
          fastEndingSoon: false,
          targetReached: false,
          eatingWindowClosing: false,
        ),
      ),
    );
    await push(
      '34_notification_settings_off',
      const NotificationSettingsScreen(),
    );

    await tester.pumpWidget(const SizedBox());
  });
}
