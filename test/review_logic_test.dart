// Unit test tambahan dari review (Desember 2026).
// Grup "SEHARUSNYA LULUS" = logika yang sudah benar sejak awal.
// Grup "BUG (sudah diperbaiki)" = bug B1-B6 dari laporan review. Test ini
// dulu gagal; sekarang harus lulus supaya bug-nya tidak muncul lagi.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fastise/features/fasting/application/fasting_controller.dart';
import 'package:fastise/features/fasting/domain/fasting_plan.dart';
import 'package:fastise/features/fasting/domain/fasting_session.dart';
import 'package:fastise/features/fasting/domain/fasting_stats.dart';
import 'package:fastise/features/fasting/domain/session_edit.dart';
import 'package:fastise/features/insights/application/insights_service.dart';
import 'package:fastise/features/insights/domain/insights.dart';
import 'package:fastise/features/ramadan/application/ramadan_service.dart';

FastingSession done(DateTime start, Duration length, {String? id}) =>
    FastingSession(
      id: id ?? '${start.microsecondsSinceEpoch}',
      planId: '16-8',
      planNameSnapshot: '16:8',
      startAt: start,
      plannedDurationMinutes: 960,
    ).complete(start.add(length));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SEHARUSNYA LULUS: timer & plan', () {
    test('progress, remaining, reachedTarget', () {
      final s = FastingSession(
        id: 'a',
        planId: '16-8',
        planNameSnapshot: '16:8',
        startAt: DateTime(2026, 1, 1, 20),
        plannedDurationMinutes: 960,
      );
      final mid = DateTime(2026, 1, 2, 4);
      expect(s.progress(mid), 0.5);
      expect(s.remaining(mid), const Duration(hours: 8));
      expect(s.reachedTarget(DateTime(2026, 1, 2, 12)), isTrue);
      // jam HP dimundurkan: timer tidak boleh negatif
      expect(s.elapsed(DateTime(2026, 1, 1, 19)), Duration.zero);
    });

    test('custom plan hanya 12..23 jam', () {
      expect(FastingPlan.custom(11), isNull);
      expect(FastingPlan.custom(24), isNull);
      expect(FastingPlan.custom(23)!.eatingHours, 1);
      expect(FastingPlan.byId('custom-abc'), isNull);
      expect(FastingPlan.byId('custom-30'), isNull);
    });

    test('end sebelum start (jam mundur) disimpan 0 detik, bukan negatif', () {
      final s = FastingSession(
        id: 'a',
        planId: '16-8',
        planNameSnapshot: '16:8',
        startAt: DateTime(2026, 1, 1, 20),
        plannedDurationMinutes: 960,
      ).complete(DateTime(2026, 1, 1, 19));
      expect(s.actualDuration, Duration.zero);
    });
  });

  group('SEHARUSNYA LULUS: validasi edit waktu', () {
    final now = DateTime(2026, 1, 10, 12);
    final other = done(DateTime(2026, 1, 9, 20), const Duration(hours: 10));
    // other: 9 Jan 20:00 -> 10 Jan 06:00

    test('masa depan ditolak', () {
      expect(
        validateSessionTimes(
          start: now.add(const Duration(minutes: 1)),
          end: null,
          now: now,
          others: const [],
        ),
        SessionEditError.inFuture,
      );
    });

    test('end <= start ditolak', () {
      expect(
        validateSessionTimes(
          start: DateTime(2026, 1, 8, 10),
          end: DateTime(2026, 1, 8, 10),
          now: now,
          others: const [],
        ),
        SessionEditError.endBeforeStart,
      );
    });

    test('lebih dari 24 jam ditolak', () {
      expect(
        validateSessionTimes(
          start: DateTime(2026, 1, 7, 10),
          end: DateTime(2026, 1, 8, 10, 1),
          now: now,
          others: const [],
        ),
        SessionEditError.tooLong,
      );
    });

    test('tumpang tindih ditolak, tapi nyambung pas (06:00) boleh', () {
      expect(
        validateSessionTimes(
          start: DateTime(2026, 1, 10, 5),
          end: null,
          now: now,
          others: [other],
        ),
        SessionEditError.overlaps,
      );
      expect(
        validateSessionTimes(
          start: DateTime(2026, 1, 10, 6),
          end: null,
          now: now,
          others: [other],
        ),
        isNull,
      );
    });

    test('editSession menandai edited & mengurutkan ulang riwayat', () {
      var clock = DateTime(2026, 1, 10, 12);
      final c = FastingController(clock: () => clock);
      c.startFasting(at: DateTime(2026, 1, 8, 20));
      clock = DateTime(2026, 1, 9, 12);
      final first = c.endFasting()!;
      c.startFasting(at: DateTime(2026, 1, 9, 20));
      clock = DateTime(2026, 1, 10, 10);
      c.endFasting();
      clock = DateTime(2026, 1, 10, 12);
      // pindahkan sesi pertama ke tanggal 5
      expect(
        c.editSession(
          first.id,
          DateTime(2026, 1, 5, 20),
          DateTime(2026, 1, 6, 12),
        ),
        isNull,
      );
      expect(c.sessions.last.id, first.id);
      expect(c.sessions.last.edited, isTrue);
      expect(c.sessions.last.actualDuration, const Duration(hours: 16));
    });
  });

  group('SEHARUSNYA LULUS: statistik', () {
    final now = DateTime(2026, 1, 10, 9); // Sabtu
    final sessions = [
      done(DateTime(2026, 1, 9, 20), const Duration(hours: 13)),
      done(DateTime(2026, 1, 8, 20), const Duration(hours: 16)),
      done(DateTime(2026, 1, 6, 20), const Duration(hours: 18)),
    ];

    test('streak hidup sampai hari ini selesai; hari bolong memutus', () {
      expect(currentStreakDays(sessions, now), 2); // 9 & 8, 7 bolong
    });

    test('rata-rata & total', () {
      final st = statsFor(sessions);
      expect(st.count, 3);
      expect(st.average, const Duration(hours: 47) ~/ 3);
      expect(statsFor(const []).average, isNull);
    });

    test('dailyTotals 7 hari, dihitung dari tanggal mulai', () {
      final d = dailyTotals(sessions, now, 7);
      expect(d.length, 7);
      expect(d.last.day, DateTime(2026, 1, 10));
      expect(d[5].total, const Duration(hours: 13)); // 9 Jan
      expect(d.last.total, Duration.zero);
    });

    test('startOfWeek = Senin', () {
      expect(startOfWeek(now), DateTime(2026, 1, 5));
    });

    test('monthSummary & planResult', () {
      final m = monthSummary(sessions, 2026, 1);
      expect(m.fastedDays, {9, 8, 6});
      final r = planResult(
        plannedKeys: {'2026-01-08', '2026-01-07', '2025-12-31', 'rusak'},
        summary: m,
        year: 2026,
        month: 1,
      );
      expect(r.planned, 2);
      expect(r.fasted, 1);
    });
  });

  group('SEHARUSNYA LULUS: berat badan', () {
    late InsightsService svc;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      svc = InsightsService(prefs: await SharedPreferences.getInstance());
    });

    test('satu entri per hari, entri baru menggantikan', () async {
      await svc.addEntry(DateTime(2026, 1, 1, 7), 70);
      await svc.addEntry(DateTime(2026, 1, 1, 21), 69.5);
      expect(svc.entries.length, 1);
      expect(svc.latest!.kg, 69.5);
    });

    test(
      'target perlu tinggi dulu & dihapus kalau tinggi baru tidak cocok',
      () async {
        expect(await svc.setTarget(60), isNotNull);
        await svc.setHeight(170);
        expect(await svc.setTarget(55), isNull);
        await svc.setHeight(180); // minimum target jadi 60.0
        expect(svc.targetKg, isNull);
      },
    );

    test('di luar 20..400 kg ditolak', () async {
      expect(await svc.addEntry(DateTime(2026, 1, 1), 19.9), isNotNull);
      expect(await svc.addEntry(DateTime(2026, 1, 1), 400.1), isNotNull);
    });
  });

  group('SEHARUSNYA LULUS: pengaturan Ramadan', () {
    test('offset hijriah dibatasi -2..2, kota tak dikenal dibuang', () {
      final s = RamadanSettings.fromJson({'hijriOffset': 9, 'cityId': 'x'});
      expect(s.hijriOffset, 2);
      expect(s.cityId, isNull);
      expect(const RamadanSettings().copyWith(hijriOffset: -5).hijriOffset, -2);
    });
  });

  // ------------------------------------------------------------------ BUG --

  group('BUG (sudah diperbaiki)', () {
    test(
      'B1: "Adjust start time" di Home menolak waktu yang menabrak riwayat',
      () {
        var clock = DateTime(2026, 1, 10, 6);
        final c = FastingController(clock: () => clock);
        c.startFasting(at: DateTime(2026, 1, 9, 20));
        c.endFasting(); // 9 Jan 20:00 -> 10 Jan 06:00
        clock = DateTime(2026, 1, 10, 8);
        c.startFasting();
        // pilih jam 05:00 di time picker: menabrak sesi yang selesai 06:00
        expect(
          c.adjustActiveStartTime(DateTime(2026, 1, 10, 5)),
          SessionEditError.overlaps,
        );
        expect(c.activeSession!.startAt, DateTime(2026, 1, 10, 8));
        // 06:00 pas (nyambung) tetap boleh
        expect(c.adjustActiveStartTime(DateTime(2026, 1, 10, 6)), isNull);
        expect(c.activeSession!.startAt, DateTime(2026, 1, 10, 6));
      },
    );

    test('B2: "Adjust start time" menandai sesi sebagai edited', () {
      var clock = DateTime(2026, 1, 10, 8);
      final c = FastingController(clock: () => clock);
      c.startFasting();
      c.adjustActiveStartTime(DateTime(2026, 1, 10, 6));
      clock = DateTime(2026, 1, 10, 22);
      expect(c.endFasting()!.edited, isTrue);
    });

    test('B3: edit start puasa Ramadan, target tetap maghrib', () {
      var clock = DateTime(2026, 3, 2, 5);
      final maghrib = DateTime(2026, 3, 2, 17, 50);
      final c = FastingController(clock: () => clock)
        ..dawnToDuskTarget = (start) => (end: maghrib, name: 'Ramadan');
      c.startFasting();
      expect(c.activeSession!.targetEndAt, maghrib);
      clock = DateTime(2026, 3, 2, 9);
      // user lupa tekan start, koreksi jadi 04:30 (imsak)
      c.editActiveStart(DateTime(2026, 3, 2, 4, 30));
      expect(c.activeSession!.targetEndAt, maghrib);
    });

    test('B4: berat/tinggi "NaN" ditolak, bukan bikin crash', () async {
      SharedPreferences.setMockInitialValues({});
      final svc = InsightsService(prefs: await SharedPreferences.getInstance());
      final parsed = double.tryParse('NaN'); // persis cara _parseNumber
      expect(validateWeight(parsed), isNotNull);
      expect(validateHeight(double.tryParse('nan')), isNotNull);
      expect(await svc.addEntry(DateTime(2026, 1, 1), parsed), isNotNull);
      expect(svc.entries, isEmpty);
    });

    test('B5: sesi yang lupa di-stop disimpan maksimal 24 jam', () {
      var clock = DateTime(2026, 1, 1, 20);
      final c = FastingController(clock: () => clock);
      c.startFasting();
      clock = DateTime(2026, 1, 4, 8); // baru ingat 2,5 hari kemudian
      final s = c.endFasting()!;
      expect(
        s.actualDuration <= maxSessionLength,
        isTrue,
        reason:
            'tersimpan ${s.actualDuration.inHours} jam, padahal aturan '
            'edit membatasi 24 jam; sesi ini juga tidak bisa di-"Save" '
            'tanpa diubah',
      );
    });

    test('B6: data demo tidak menimpa sesi asli', () {
      var clock = DateTime(2026, 1, 10, 12);
      final c = FastingController(clock: () => clock);
      c.startFasting(at: DateTime(2026, 1, 9, 18));
      clock = DateTime(2026, 1, 10, 10);
      c.endFasting();
      clock = DateTime(2026, 1, 10, 12);
      c.loadSampleDemoData(); // demo 9 Jan 19:30 -> 10 Jan 11:55
      final real = c.sessions.firstWhere((s) => !s.id.startsWith('demo-'));
      final overlaps = c.sessions.where(
        (s) =>
            s.id != real.id &&
            s.startAt.isBefore(real.endAt!) &&
            real.startAt.isBefore(s.endAt!),
      );
      expect(overlaps, isEmpty);
    });
  });
}
