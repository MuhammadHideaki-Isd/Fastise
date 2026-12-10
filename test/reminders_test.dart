import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fastise/features/fasting/application/fasting_controller.dart';
import 'package:fastise/features/fasting/domain/fasting_plan.dart';
import 'package:fastise/features/fasting/domain/fasting_session.dart';
import 'package:fastise/features/notifications/application/reminder_service.dart';
import 'package:fastise/features/notifications/domain/reminders.dart';

FastingSession _active(
  DateTime start, {
  int hours = 16,
  String plan = '16-8',
}) => FastingSession(
  id: 'a',
  planId: plan,
  planNameSnapshot: '16:8',
  startAt: start,
  plannedDurationMinutes: hours * 60,
);

void main() {
  final start = DateTime(2026, 1, 5, 20); // Mon 20:00, target Tue 12:00

  group('plannedReminders', () {
    test('running fast: ending soon at target - 30 min, then target', () {
      final r = plannedReminders(
        active: _active(start),
        lastCompleted: null,
        settings: const ReminderSettings(),
        now: start.add(const Duration(hours: 1)),
      );
      expect(r.map((e) => e.kind), [
        ReminderKind.fastEndingSoon,
        ReminderKind.targetReached,
      ]);
      expect(r[0].at, DateTime(2026, 1, 6, 11, 30));
      expect(r[1].at, DateTime(2026, 1, 6, 12));
      expect(r[0].body, contains('12:00'));
    });

    test('lead time is configurable', () {
      final r = plannedReminders(
        active: _active(start),
        lastCompleted: null,
        settings: const ReminderSettings(leadMinutes: 60),
        now: start,
      );
      expect(r.first.at, DateTime(2026, 1, 6, 11));
      expect(r.first.title, 'Fast ends in 60 min');
    });

    test('times already passed are dropped', () {
      final r = plannedReminders(
        active: _active(start),
        lastCompleted: null,
        settings: const ReminderSettings(),
        now: DateTime(2026, 1, 6, 11, 45),
      );
      expect(r.map((e) => e.kind), [ReminderKind.targetReached]);
    });

    test('switched-off reminders are not scheduled', () {
      final r = plannedReminders(
        active: _active(start),
        lastCompleted: null,
        settings: const ReminderSettings(
          fastEndingSoon: false,
          targetReached: false,
        ),
        now: start,
      );
      expect(r, isEmpty);
    });

    test('after a fast: eating window closing, from the real end time', () {
      final done = _active(start).complete(DateTime(2026, 1, 6, 12, 10));
      final r = plannedReminders(
        active: null,
        lastCompleted: done,
        settings: const ReminderSettings(),
        now: DateTime(2026, 1, 6, 12, 11),
      );
      // 16:8 -> 8 h eating window: closes 20:10, warn at 19:40.
      expect(r.single.kind, ReminderKind.eatingWindowClosing);
      expect(r.single.at, DateTime(2026, 1, 6, 19, 40));
      expect(r.single.body, 'It closes at 20:10.');
    });

    test('a running fast replaces the eating window reminder', () {
      final done = _active(start).complete(DateTime(2026, 1, 6, 12));
      final r = plannedReminders(
        active: _active(DateTime(2026, 1, 6, 13)),
        lastCompleted: done,
        settings: const ReminderSettings(),
        now: DateTime(2026, 1, 6, 13),
      );
      expect(r.any((e) => e.kind == ReminderKind.eatingWindowClosing), isFalse);
    });

    test('unknown plan id derives the eating window from planned hours', () {
      final done = _active(
        start,
        hours: 18,
        plan: 'custom',
      ).complete(DateTime(2026, 1, 6, 14));
      final r = plannedReminders(
        active: null,
        lastCompleted: done,
        settings: const ReminderSettings(),
        now: DateTime(2026, 1, 6, 14),
      );
      expect(r.single.at, DateTime(2026, 1, 6, 19, 30)); // 14:00 + 6 h - 30 m
    });
  });

  test('settings fall back to defaults on malformed data', () {
    final s = ReminderSettings.fromJson({
      'fastEndingSoon': 'yes',
      'targetReached': false,
      'leadMinutes': 999,
    });
    expect(s.fastEndingSoon, isTrue);
    expect(s.targetReached, isFalse);
    expect(s.leadMinutes, 30);
    expect(ReminderSettings.fromJson(null).leadMinutes, 30);
  });

  group('ReminderService', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    late _FakePlatform platform;
    late FastingController controller;
    late DateTime now;

    Future<ReminderService> attach() async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      now = DateTime(2026, 1, 5, 20);
      controller = FastingController(
        plan: FastingPlan.defaultPlan,
        clock: () => now,
      );
      final service = ReminderService(prefs: p, platform: platform);
      await service.attach(controller);
      return service;
    }

    setUp(() => platform = _FakePlatform());

    test('start, end and cancel keep the schedule in sync', () async {
      await attach();
      expect(platform.scheduled, isEmpty);

      controller.startFasting();
      await pumpEventQueue();
      expect(platform.scheduled.map((r) => r.kind), [
        ReminderKind.fastEndingSoon,
        ReminderKind.targetReached,
      ]);

      now = DateTime(2026, 1, 6, 12, 5);
      controller.endFasting();
      await pumpEventQueue();
      expect(platform.scheduled.single.kind, ReminderKind.eatingWindowClosing);

      controller.startFasting();
      controller.cancelFasting();
      await pumpEventQueue();
      expect(platform.scheduled.single.kind, ReminderKind.eatingWindowClosing);
    });

    test('asks for permission once, on the first fast only', () async {
      await attach();
      controller.startFasting();
      await pumpEventQueue();
      controller.cancelFasting();
      controller.startFasting();
      await pumpEventQueue();
      expect(platform.permissionRequests, 1);
    });

    test('platform failures never break fasting', () async {
      platform.fail = true;
      await attach();
      expect(controller.startFasting(), isNotNull);
      await pumpEventQueue();
      expect(controller.isFasting, isTrue);
    });

    test('settings are saved and applied', () async {
      final service = await attach();
      await service.updateSettings(
        const ReminderSettings(fastEndingSoon: false, leadMinutes: 15),
      );
      controller.startFasting();
      await pumpEventQueue();
      expect(platform.scheduled.single.kind, ReminderKind.targetReached);

      final reloaded = ReminderService(
        prefs: await SharedPreferences.getInstance(),
        platform: platform,
      );
      expect(reloaded.settings.leadMinutes, 15);
      expect(reloaded.settings.fastEndingSoon, isFalse);
    });

    test('inexact scheduling when exact alarms are not allowed', () async {
      platform.exact = false;
      await attach();
      controller.startFasting();
      await pumpEventQueue();
      expect(platform.lastExact, isFalse);
    });
  });
}

class _FakePlatform implements ReminderPlatform {
  List<Reminder> scheduled = [];
  bool? lastExact;
  bool exact = true;
  bool fail = false;
  int permissionRequests = 0;

  void _maybeFail() {
    if (fail) throw StateError('plugin unavailable');
  }

  @override
  Future<void> init() async => _maybeFail();

  @override
  Future<ReminderPermissions> permissions() async {
    _maybeFail();
    return ReminderPermissions(notifications: true, exact: exact);
  }

  @override
  Future<void> requestNotifications() async {
    permissionRequests++;
    _maybeFail();
  }

  @override
  Future<void> requestExactAlarms() async => _maybeFail();

  @override
  Future<void> openNotificationSettings() async => _maybeFail();

  @override
  Future<void> replace(List<Reminder> reminders, {required bool exact}) async {
    _maybeFail();
    scheduled = reminders;
    lastExact = exact;
  }
}
