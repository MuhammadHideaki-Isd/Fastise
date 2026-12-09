import '../../fasting/domain/fasting_session.dart';

// ------------------------------------------------------------ month stats --

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

DateTime? parseDateKey(String key) {
  final p = key.split('-');
  if (p.length != 3) return null;
  final y = int.tryParse(p[0]), m = int.tryParse(p[1]), d = int.tryParse(p[2]);
  if (y == null || m == null || d == null) return null;
  final date = DateTime(y, m, d);
  return date.month == m && date.day == d ? date : null;
}

int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// Totals for one calendar month (sessions counted by their start date).
class MonthSummary {
  const MonthSummary({
    required this.count,
    required this.total,
    required this.fastedDays,
  });

  final int count;
  final Duration total;

  /// Day-of-month numbers with at least one finished fast.
  final Set<int> fastedDays;

  Duration? get average => count == 0 ? null : total ~/ count;
}

MonthSummary monthSummary(List<FastingSession> sessions, int year, int month) {
  var count = 0;
  var total = Duration.zero;
  final days = <int>{};
  for (final s in sessions) {
    if (s.status != SessionStatus.completed) continue;
    if (s.startAt.year != year || s.startAt.month != month) continue;
    count++;
    total += s.actualDuration;
    days.add(s.startAt.day);
  }
  return MonthSummary(count: count, total: total, fastedDays: days);
}

/// How a month's planned days turned out. Neutral numbers, no judgement.
class PlanResult {
  const PlanResult({required this.planned, required this.fasted});

  /// Days marked as planned in the month.
  final int planned;

  /// Planned days that have a finished fast.
  final int fasted;
}

PlanResult planResult({
  required Set<String> plannedKeys,
  required MonthSummary summary,
  required int year,
  required int month,
}) {
  var planned = 0;
  var fasted = 0;
  for (final key in plannedKeys) {
    final d = parseDateKey(key);
    if (d == null || d.year != year || d.month != month) continue;
    planned++;
    if (summary.fastedDays.contains(d.day)) fasted++;
  }
  return PlanResult(planned: planned, fasted: fasted);
}

// ----------------------------------------------------------------- weight --

class WeightEntry {
  const WeightEntry(this.day, this.kg);

  /// 'yyyy-mm-dd' (one entry per day; a new one replaces it).
  final String day;
  final double kg;

  DateTime get date => parseDateKey(day)!;

  Map<String, Object?> toJson() => {'day': day, 'kg': kg};

  static WeightEntry? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final day = json['day'];
    final kg = json['kg'];
    if (day is! String || parseDateKey(day) == null || kg is! num) return null;
    if (validateWeight(kg.toDouble()) != null) return null;
    return WeightEntry(day, kg.toDouble());
  }
}

const minHeightCm = 100.0;
const maxHeightCm = 250.0;
const minWeightKg = 20.0;
const maxWeightKg = 400.0;

/// Lowest target accepted: the weight at BMI 18.5 for [heightCm], rounded
/// up to 0.1 kg so it never dips below the line.
double minTargetKg(double heightCm) {
  final m = heightCm / 100;
  return (18.5 * m * m * 10).ceil() / 10;
}

String? validateHeight(double? cm) {
  // NaN/Infinity (e.g. typed "NaN") would pass the range check below.
  if (cm == null || !cm.isFinite) return 'Enter your height in cm.';
  if (cm < minHeightCm || cm > maxHeightCm) {
    return 'Enter a height between ${minHeightCm.round()} and '
        '${maxHeightCm.round()} cm.';
  }
  return null;
}

String? validateWeight(double? kg) {
  if (kg == null || !kg.isFinite) return 'Enter a weight in kg.';
  if (kg < minWeightKg || kg > maxWeightKg) {
    return 'Enter a weight between ${minWeightKg.round()} and '
        '${maxWeightKg.round()} kg.';
  }
  return null;
}

/// A target is optional; when set it may not be below the BMI 18.5 weight.
/// The message states the accepted range and nothing else.
String? validateTarget(double? kg, double heightCm) {
  if (kg == null) return null;
  final floor = minTargetKg(heightCm);
  if (kg < floor) {
    return 'For a height of ${heightCm.round()} cm, Fastise accepts targets '
        'from ${floor.toStringAsFixed(1)} kg.';
  }
  return validateWeight(kg);
}
