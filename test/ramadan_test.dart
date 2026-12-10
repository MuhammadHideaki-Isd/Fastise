import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fastise/features/autostart/application/auto_start_service.dart';
import 'package:fastise/features/autostart/domain/auto_start.dart';
import 'package:fastise/features/fasting/application/fasting_controller.dart';
import 'package:fastise/features/notifications/domain/reminders.dart';
import 'package:fastise/features/ramadan/application/ramadan_service.dart';
import 'package:fastise/features/ramadan/domain/cities.dart';
import 'package:fastise/features/ramadan/domain/dawn_to_dusk.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final malang = City.byId('malang')!;
  // Monday 2 March 2026, during Ramadan 1447.
  final monday = DateTime(2026, 3, 2);
  final times = dawnToDusk(malang, monday);

  // These tests write "Sunday evening" etc. as local clock times, so they
  // only make sense when this computer runs on WIB like Malang. Elsewhere
  // (e.g. a UTC CI runner) run them with TZ=Asia/Jakarta.
  final notWib = DateTime(2026, 3, 2).timeZoneOffset != const Duration(hours: 7)
      ? 'Needs WIB: run with TZ=Asia/Jakarta'
      : null;

  late DateTime now;
  late FastingController controller;
  late AutoStartService autoStart;
  late RamadanService ramadan;
  AutoStartService? toDispose;

  Future<void> setUpServices({RamadanSettings? settings}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    now = DateTime(2026, 3, 1, 21); // Sunday evening
    controller = FastingController(clock: () => now);
    autoStart = toDispose = AutoStartService(prefs: prefs)..attach(controller);
    ramadan = RamadanService(prefs: prefs)..attach(controller, autoStart);
    if (settings != null) await ramadan.update(settings);
  }

  tearDown(() {
    toDispose?.dispose();
    toDispose = null;
  });

  test('Ramadan mode: a fast started by hand runs to maghrib', () async {
    await setUpServices(
      settings: const RamadanSettings(ramadanMode: true, cityId: 'malang'),
    );
    now = times.subuh;
    final s = controller.startFasting()!;
    expect(s.targetEndAt, times.maghrib);
    expect(s.planNameSnapshot, 'Ramadan');
  }, skip: notWib);

  test('outside Ramadan mode, or after maghrib, the plan is used', () async {
    await setUpServices(settings: const RamadanSettings(cityId: 'malang'));
    now = times.subuh;
    expect(controller.startFasting()!.plannedDuration.inHours, 16);
    controller.cancelFasting();

    await ramadan.update(ramadan.settings.copyWith(ramadanMode: true));
    now = times.maghrib.add(const Duration(minutes: 30));
    expect(controller.startFasting()!.planNameSnapshot, '16:8');
  });

  test('Monday–Thursday preset starts at imsak and ends at maghrib', () async {
    await setUpServices(settings: const RamadanSettings(cityId: 'malang'));
    await autoStart.updateSchedule(
      const AutoStartSchedule(
        enabled: true,
        followImsak: true,
        weekdays: {1, 4},
      ),
    );
    expect(autoStart.upcoming().first, times.imsak);
    now = times.imsak.add(const Duration(minutes: 40));
    autoStart.check();
    final s = controller.activeSession!;
    expect(s.startAt, times.imsak);
    expect(s.targetEndAt, times.maghrib);
    expect(s.planNameSnapshot, 'Sunnah');
  }, skip: notWib);

  test('imsak-based schedule without a city never starts', () async {
    await setUpServices();
    await autoStart.updateSchedule(
      const AutoStartSchedule(
        enabled: true,
        followImsak: true,
        weekdays: {1, 4},
      ),
    );
    now = DateTime(2026, 3, 2, 12);
    autoStart.check();
    expect(controller.isFasting, isFalse);
  });

  test('imsak and maghrib reminders can be switched off separately', () async {
    await setUpServices(
      settings: const RamadanSettings(
        ramadanMode: true,
        cityId: 'malang',
        imsakReminder: false,
      ),
    );
    final r = ramadan.reminders();
    expect(r.where((e) => e.kind == ReminderKind.imsak), isEmpty);
    final maghribs = r.where((e) => e.kind == ReminderKind.maghrib).toList();
    // Sunday's maghrib has passed (now is 21:00), so 6 of the next 7 days.
    expect(maghribs, hasLength(6));
    expect(maghribs.first.at, times.maghrib);
    expect(r.map((e) => e.id).toSet(), hasLength(r.length));

    await ramadan.update(ramadan.settings.copyWith(ramadanMode: false));
    expect(ramadan.reminders(), isEmpty);
  });

  test(
    'sunnah reminders: 20:00 the evening before, marked estimated',
    () async {
      await setUpServices(
        settings: const RamadanSettings(sunnahReminders: true),
      );
      now = DateTime(2026, 4, 1, 9);
      final r = ramadan.reminders();
      expect(r, isNotEmpty);
      // A sunnah day today has no reminder left (its evening has passed).
      final first = ramadan
          .upcomingSunnah(days: 15)
          .map((d) => DateTime(d.date.year, d.date.month, d.date.day - 1, 20))
          .firstWhere((at) => at.isAfter(now));
      expect(r.first.at, first);
      expect(r.first.body, contains('Estimated'));
    },
  );

  test('settings: unknown city and out-of-range offset are cleaned', () {
    final s = RamadanSettings.fromJson({
      'ramadanMode': true,
      'cityId': 'atlantis',
      'hijriOffset': 9,
    });
    expect(s.cityId, isNull);
    expect(s.hijriOffset, RamadanSettings.maxHijriOffset);
    expect(const RamadanSettings().copyWith(hijriOffset: -5).hijriOffset, -2);
  });
}
