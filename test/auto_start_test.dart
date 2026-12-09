import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fastise/features/autostart/application/auto_start_service.dart';
import 'package:fastise/features/autostart/domain/auto_start.dart';
import 'package:fastise/features/fasting/application/fasting_controller.dart';
import 'package:fastise/features/fasting/domain/fasting_session.dart';
import 'package:fastise/features/notifications/application/reminder_service.dart';
import 'package:fastise/features/notifications/domain/reminders.dart';

// 2026-01-05 is a Monday.
DateTime _d(int day, int h, [int m = 0]) => DateTime(2026, 1, day, h, m);

const _monThu20 = AutoStartSchedule(
  enabled: true,
  minuteOfDay: 20 * 60,
  weekdays: {1, 4},
);

void main() {
  group('slots', () {
    test('only chosen weekdays, skipped days left out', () {
      final s = _monThu20.copyWith(skippedDays: {'2026-01-08'});
      expect(slotsBetween(s, _d(5, 0), _d(14, 0)), [_d(5, 20), _d(12, 20)]);
      expect(
        slotsBetween(_monThu20.copyWith(enabled: false), _d(5, 0), _d(9, 0)),
        isEmpty,
      );
    });

    test('dueSlot: starts the slot that passed, once', () {
      final s = _monThu20.copyWith(since: _d(5, 10));
      expect(
        dueSlot(
          schedule: s,
          now: _d(5, 21),
          lastHandled: null,
          active: null,
          completed: const [],
        ),
        _d(5, 20),
      );
      expect(
        dueSlot(
          schedule: s,
          now: _d(5, 21),
          lastHandled: _d(5, 20),
          active: null,
          completed: const [],
        ),
        isNull,
      );
    });

    test('dueSlot: never back-dates before the schedule was set', () {
      expect(
        dueSlot(
          schedule: _monThu20.copyWith(since: _d(5, 22)),
          now: _d(5, 23),
          lastHandled: null,
          active: null,
          completed: const [],
        ),
        isNull,
      );
    });

    test('dueSlot: not after 24 h, not over a recorded fast', () {
      final s = _monThu20.copyWith(since: _d(1, 0));
      expect(
        dueSlot(
          schedule: s,
          now: _d(6, 21), // Mon 20:00 slot is 25 h old
          lastHandled: null,
          active: null,
          completed: const [],
        ),
        isNull,
      );
      final manual = FastingSession(
        id: 'm',
        planId: '16-8',
        planNameSnapshot: '16:8',
        startAt: _d(5, 19),
        plannedDurationMinutes: 960,
      ).complete(_d(6, 8));
      expect(
        dueSlot(
          schedule: s,
          now: _d(6, 9),
          lastHandled: null,
          active: null,
          completed: [manual],
        ),
        isNull,
      );
    });

    test('upcoming slots skip the running fast window', () {
      final running = FastingSession(
        id: 'r',
        planId: '16-8',
        planNameSnapshot: '16:8',
        startAt: _d(8, 19),
        plannedDurationMinutes: 960,
      );
      expect(
        upcomingSlots(
          schedule: _monThu20,
          now: _d(8, 19, 30),
          lastHandled: null,
          active: running,
          days: 5,
        ),
        [_d(12, 20)],
      );
    });

    test('schedule JSON is validated', () {
      final s = AutoStartSchedule.fromJson({
        'enabled': true,
        'minuteOfDay': 5000,
        'weekdays': [0, 9, 'x'],
      });
      expect(s.enabled, isTrue);
      expect(s.minuteOfDay, 1200);
      expect(s.weekdays, {1, 2, 3, 4, 5, 6, 7});
      expect(AutoStartSchedule.fromJson('nonsense').enabled, isFalse);
      final back = AutoStartSchedule.fromJson(
        _monThu20.copyWith(since: _d(5, 10)).toJson(),
      );
      expect(back.weekdays, {1, 4});
      expect(back.since, _d(5, 10));
    });
  });

  group('notifications', () {
    test('slot ids are stable, distinct and recognised', () {
      final a = slotNotificationId(_d(5, 20), 0);
      expect(slotNotificationId(_d(5, 20), 0), a);
      expect(slotNotificationId(_d(5, 20), 1), a + 1);
      expect(slotNotificationId(_d(5, 20, 1), 0), isNot(a));
      expect(Reminder.isFastiseId(a), isTrue);
      expect(Reminder.isFastiseId(101), isTrue);
      expect(Reminder.isFastiseId(7), isFalse);
      expect(a, lessThan(0x7fffffff));
    });

    test('a slot always gets a start notice carrying its Cancel slot', () {
      final r = autoStartReminders(
        slots: [_d(5, 20)],
        fastingHours: 16,
        planName: '16:8',
        settings: const ReminderSettings(
          fastEndingSoon: false,
          targetReached: false,
        ),
      );
      expect(r.single.kind, ReminderKind.autoStarted);
      expect(r.single.autoStartSlot, _d(5, 20));
      expect(r.single.at, _d(5, 20));
    });
  });

  group('AutoStartService', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    late DateTime now;
    late FastingController controller;
    late AutoStartService service;
    late SharedPreferences prefs;

    Future<void> setUpService() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      now = _d(5, 10);
      controller = FastingController(clock: () => now);
      service = AutoStartService(prefs: prefs)..attach(controller);
      await service.updateSchedule(_monThu20);
    }

    tearDown(() => service.dispose());

    test('records the fast with the scheduled start time', () async {
      await setUpService();
      now = _d(5, 20, 7); // app opened 7 min late
      service.check();
      expect(controller.activeSession!.startAt, _d(5, 20));
      // Ending it later does not re-start the same slot.
      now = _d(6, 12);
      controller.endFasting();
      service.check();
      expect(controller.isFasting, isFalse);
      expect(controller.sessions.single.startAt, _d(5, 20));
    });

    test('Cancel from the notification after it started: not saved', () async {
      await setUpService();
      now = _d(5, 20, 1);
      service.check();
      expect(controller.isFasting, isTrue);
      // The background isolate writes the cancellation; resume applies it.
      await AutoStartStore.recordCancel(prefs, _d(5, 20));
      service.check();
      expect(controller.isFasting, isFalse);
      expect(controller.sessions, isEmpty);
    });

    test('Cancel before the app ever ran: never starts', () async {
      await setUpService();
      await AutoStartStore.recordCancel(prefs, _d(5, 20));
      now = _d(5, 23);
      service.check();
      expect(controller.isFasting, isFalse);
    });

    test('skip one day keeps the schedule on', () async {
      await setUpService();
      await service.toggleSkip(_d(5, 20));
      now = _d(5, 21);
      service.check();
      expect(controller.isFasting, isFalse);
      expect(service.schedule.enabled, isTrue);
      now = _d(8, 20, 30); // Thursday still starts
      service.check();
      expect(controller.activeSession!.startAt, _d(8, 20));
    });

    test('a fast started by hand is never replaced', () async {
      await setUpService();
      now = _d(5, 19);
      controller.startFasting();
      now = _d(5, 21);
      service.check();
      expect(controller.activeSession!.startAt, _d(5, 19));
    });

    test('upcoming slots are scheduled as notifications', () async {
      await setUpService();
      final platform = _RecordingPlatform();
      final reminders = ReminderService(prefs: prefs, platform: platform);
      await reminders.attach(controller, autoStart: service);
      expect(
        platform.scheduled.where((r) => r.kind == ReminderKind.autoStarted),
        isNotEmpty,
      );
      expect(platform.scheduled.first.autoStartSlot, _d(5, 20));
      reminders.dispose();
    });
  });
}

class _RecordingPlatform implements ReminderPlatform {
  List<Reminder> scheduled = [];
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
  Future<void> replace(List<Reminder> r, {required bool exact}) async =>
      scheduled = r;
}
