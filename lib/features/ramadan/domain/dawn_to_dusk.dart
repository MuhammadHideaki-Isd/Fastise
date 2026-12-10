import 'package:adhan_dart/adhan_dart.dart';
import 'package:hijri/hijri_calendar.dart';

import 'cities.dart';

/// Imsak, subuh and maghrib for one city on one day. Times are absolute
/// instants (shown in the phone's local time).
class DawnToDusk {
  const DawnToDusk({
    required this.imsak,
    required this.subuh,
    required this.maghrib,
  });

  final DateTime imsak;
  final DateTime subuh;
  final DateTime maghrib;
}

/// Kemenag RI parameters: subuh at sun -20°, isya -18°, 2 min ihtiyat on
/// subuh, rounded up. Maghrib gets +3 min: 2 min ihtiyat plus ~1 min for
/// the horizon dip Kemenag includes. Imsak = subuh - 10 min.
///
/// Checked against the Kemenag schedule for Ramadan 1447 H in Jakarta,
/// Surakarta and Malang: every imsak and maghrib within 1 minute (see
/// test/prayer_times_kemenag_test.dart).
CalculationParameters kemenagParameters() =>
    CalculationMethodParameters.indonesian()
      ..adjustments = {Prayer.fajr: 2, Prayer.maghrib: 3}
      ..rounding = Rounding.up;

const imsakBeforeSubuh = Duration(minutes: 10);

DawnToDusk dawnToDusk(City city, DateTime day) {
  final t = PrayerTimes(
    date: DateTime(day.year, day.month, day.day),
    coordinates: Coordinates(city.lat, city.lng),
    calculationParameters: kemenagParameters(),
  );
  return DawnToDusk(
    imsak: t.fajr.subtract(imsakBeforeSubuh).toLocal(),
    subuh: t.fajr.toLocal(),
    maghrib: t.maghrib.toLocal(),
  );
}

// ---------------------------------------------------------------- Hijri --

const hijriMonthNames = [
  'Muharram',
  'Safar',
  'Rabiul Awal',
  'Rabiul Akhir',
  'Jumadil Awal',
  'Jumadil Akhir',
  'Rajab',
  'Syaban',
  'Ramadan',
  'Syawal',
  'Zulkaidah',
  'Zulhijah',
];

class HijriDay {
  const HijriDay(this.year, this.month, this.day);
  final int year;
  final int month;
  final int day;

  String get label => '$day ${hijriMonthNames[month - 1]} $year H';
}

/// Estimated Hijri date (Umm al-Qura tables). [offsetDays] lets the user
/// line it up with the official Indonesian date, which can differ by a day.
HijriDay hijriFor(DateTime day, {int offsetDays = 0}) {
  final h = HijriCalendar.fromDate(
    DateTime(day.year, day.month, day.day + offsetDays),
  );
  return HijriDay(h.hYear, h.hMonth, h.hDay);
}

enum SunnahKind {
  ayyamulBidh('Ayyamul Bidh'),
  arafah('Arafah'),
  asyura('Asyura');

  const SunnahKind(this.label);
  final String label;
}

class SunnahDay {
  const SunnahDay(this.date, this.kind, this.hijri);
  final DateTime date;
  final SunnahKind kind;
  final HijriDay hijri;
}

/// Sunnah fasting days in the next [days] days, by estimated Hijri date:
/// 13–15 of every month (except Ramadan), 9 Zulhijah (Arafah) and
/// 10 Muharram (Asyura). 13 Zulhijah is a tasyrik day, so it is left out.
List<SunnahDay> upcomingSunnahDays(
  DateTime from, {
  int days = 60,
  int offsetDays = 0,
}) {
  final out = <SunnahDay>[];
  final start = DateTime(from.year, from.month, from.day);
  for (var i = 0; i < days; i++) {
    final date = DateTime(start.year, start.month, start.day + i);
    final h = hijriFor(date, offsetDays: offsetDays);
    SunnahKind? kind;
    if (h.month == 12 && h.day == 9) {
      kind = SunnahKind.arafah;
    } else if (h.month == 1 && h.day == 10) {
      kind = SunnahKind.asyura;
    } else if (h.day >= 13 &&
        h.day <= 15 &&
        h.month != 9 &&
        !(h.month == 12 && h.day == 13)) {
      kind = SunnahKind.ayyamulBidh;
    }
    if (kind != null) out.add(SunnahDay(date, kind, h));
  }
  return out;
}
