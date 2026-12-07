import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:fastise/features/ramadan/domain/cities.dart';
import 'package:fastise/features/ramadan/domain/dawn_to_dusk.dart';

/// Official Kemenag schedules (Bimas Islam data, via api.myquran.com) for
/// Feb–Mar 2026, which covers Ramadan 1447 H (19 Feb – 20 Mar 2026).
/// fixture id -> our city id.
const _fixtures = {'1301': 'jakarta', '1434': 'surakarta', '1634': 'malang'};

int _minutes(String hhmm) =>
    int.parse(hhmm.substring(0, 2)) * 60 + int.parse(hhmm.substring(3));

/// Wall-clock minutes in WIB (UTC+7), which all three cities use.
int _wib(DateTime t) {
  final w = t.toUtc().add(const Duration(hours: 7));
  return w.hour * 60 + w.minute;
}

void main() {
  for (final entry in _fixtures.entries) {
    final city = City.byId(entry.value)!;
    test('${city.name}: imsak and maghrib within 2 min of Kemenag', () {
      var days = 0;
      var worstImsak = 0;
      var worstMaghrib = 0;
      for (final month in ['02', '03']) {
        final file = File(
          'test/fixtures/kemenag_${entry.key}_2026_$month.json',
        );
        final rows =
            (jsonDecode(file.readAsStringSync())['data']['jadwal'] as List)
                .cast<Map<String, dynamic>>();
        for (final row in rows) {
          final date = DateTime.parse(row['date'] as String);
          final t = dawnToDusk(city, date);
          final dImsak = _wib(t.imsak) - _minutes(row['imsak'] as String);
          final dMaghrib = _wib(t.maghrib) - _minutes(row['maghrib'] as String);
          expect(
            dImsak.abs(),
            lessThanOrEqualTo(2),
            reason: '${row['date']} imsak',
          );
          expect(
            dMaghrib.abs(),
            lessThanOrEqualTo(2),
            reason: '${row['date']} maghrib',
          );
          if (dImsak.abs() > worstImsak) worstImsak = dImsak.abs();
          if (dMaghrib.abs() > worstMaghrib) worstMaghrib = dMaghrib.abs();
          days++;
        }
      }
      expect(days, 59);
      // Today's parameters give at most 1 minute; keep that from regressing.
      expect(worstImsak, lessThanOrEqualTo(1));
      expect(worstMaghrib, lessThanOrEqualTo(1));
    });
  }

  test('imsak is 10 minutes before subuh', () {
    final t = dawnToDusk(City.byId('jakarta')!, DateTime(2026, 3, 1));
    expect(t.subuh.difference(t.imsak), const Duration(minutes: 10));
    expect(t.maghrib.isAfter(t.subuh), isTrue);
  });

  group('Hijri (estimate)', () {
    test('1 Ramadan 1447: Umm al-Qura 18 Feb, one-day shift gives 19 Feb', () {
      final uaq = hijriFor(DateTime(2026, 2, 18));
      expect([uaq.year, uaq.month, uaq.day], [1447, 9, 1]);
      // Indonesia started a day later; the user shifts by -1 day.
      final id = hijriFor(DateTime(2026, 2, 19), offsetDays: -1);
      expect([id.year, id.month, id.day], [1447, 9, 1]);
      expect(id.label, '1 Ramadan 1447 H');
    });

    test('sunnah days match their Hijri dates; none in Ramadan', () {
      final days = upcomingSunnahDays(DateTime(2026, 1, 1), days: 400);
      expect(days.where((d) => d.kind == SunnahKind.arafah), hasLength(1));
      expect(days.where((d) => d.kind == SunnahKind.asyura), hasLength(1));
      for (final d in days) {
        final h = hijriFor(d.date);
        switch (d.kind) {
          case SunnahKind.arafah:
            expect([h.month, h.day], [12, 9]);
          case SunnahKind.asyura:
            expect([h.month, h.day], [1, 10]);
          case SunnahKind.ayyamulBidh:
            expect(h.day, inInclusiveRange(13, 15));
            expect(h.month, isNot(9));
            expect(h.month == 12 && h.day == 13, isFalse);
        }
      }
    });

    test('shifting the Hijri date moves sunnah days by the same amount', () {
      final base = upcomingSunnahDays(DateTime(2026, 4, 1), days: 40);
      final shifted = upcomingSunnahDays(
        DateTime(2026, 4, 1),
        days: 40,
        offsetDays: -1,
      );
      expect(shifted.first.date, base.first.date.add(const Duration(days: 1)));
    });
  });
}
