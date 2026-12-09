import '../../fasting/domain/fasting_session.dart';
import '../../fasting/domain/session_edit.dart';

/// When fasts start on their own: a time of day on chosen weekdays.
class AutoStartSchedule {
  const AutoStartSchedule({
    this.enabled = false,
    this.minuteOfDay = 20 * 60,
    this.weekdays = const {1, 2, 3, 4, 5, 6, 7},
    this.since,
    this.skippedDays = const {},
    this.followImsak = false,
  });

  final bool enabled;

  /// Start at each day's imsak (city from Ramadan settings) instead of a
  /// fixed time; used by the Monday–Thursday sunnah preset and Ramadan.
  final bool followImsak;

  /// Start time as minutes after midnight (local time).
  final int minuteOfDay;

  /// DateTime.weekday values: 1 = Monday … 7 = Sunday.
  final Set<int> weekdays;

  /// When the schedule was last switched on or changed. Slots before it are
  /// never started, so turning it on at 22:00 does not back-date a 20:00 fast.
  final DateTime? since;

  /// Single days skipped without switching the schedule off ('yyyy-mm-dd').
  final Set<String> skippedDays;

  AutoStartSchedule copyWith({
    bool? enabled,
    int? minuteOfDay,
    Set<int>? weekdays,
    DateTime? since,
    Set<String>? skippedDays,
    bool? followImsak,
  }) => AutoStartSchedule(
    enabled: enabled ?? this.enabled,
    minuteOfDay: minuteOfDay ?? this.minuteOfDay,
    weekdays: weekdays ?? this.weekdays,
    since: since ?? this.since,
    skippedDays: skippedDays ?? this.skippedDays,
    followImsak: followImsak ?? this.followImsak,
  );

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'minuteOfDay': minuteOfDay,
    'weekdays': weekdays.toList()..sort(),
    'since': since?.toUtc().toIso8601String(),
    'skippedDays': skippedDays.toList()..sort(),
    'followImsak': followImsak,
  };

  /// Malformed data falls back to "off" with defaults, never throws.
  static AutoStartSchedule fromJson(Object? json) {
    if (json is! Map) return const AutoStartSchedule();
    try {
      final minute = json['minuteOfDay'];
      final days = (json['weekdays'] as List?)
          ?.whereType<int>()
          .where((d) => d >= 1 && d <= 7)
          .toSet();
      return AutoStartSchedule(
        enabled: json['enabled'] == true,
        minuteOfDay: minute is int && minute >= 0 && minute < 1440
            ? minute
            : 20 * 60,
        weekdays: days == null || days.isEmpty
            ? const {1, 2, 3, 4, 5, 6, 7}
            : days,
        since: DateTime.tryParse('${json['since']}')?.toLocal(),
        skippedDays:
            (json['skippedDays'] as List?)?.whereType<String>().toSet() ?? {},
        followImsak: json['followImsak'] == true,
      );
    } catch (_) {
      return const AutoStartSchedule();
    }
  }
}

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Imsak for a calendar day, or null when no city is set.
typedef ImsakFor = DateTime? Function(DateTime day);

/// Scheduled start times in (from, to], oldest first. Skipped days and
/// unchosen weekdays are left out. Built from local dates, so a DST change
/// keeps the wall-clock time. With `followImsak`, each slot is that day's
/// imsak from [imsakFor] (no city: no slots).
List<DateTime> slotsBetween(
  AutoStartSchedule s,
  DateTime from,
  DateTime to, {
  ImsakFor? imsakFor,
}) {
  final out = <DateTime>[];
  if (!s.enabled) return out;
  if (s.followImsak && imsakFor == null) return out;
  var day = DateTime(from.year, from.month, from.day);
  while (!day.isAfter(to)) {
    final slot = s.followImsak
        ? imsakFor!(day)
        : DateTime(
            day.year,
            day.month,
            day.day,
            s.minuteOfDay ~/ 60,
            s.minuteOfDay % 60,
          );
    if (slot != null &&
        slot.isAfter(from) &&
        !slot.isAfter(to) &&
        s.weekdays.contains(slot.weekday) &&
        !s.skippedDays.contains(dayKey(slot))) {
      out.add(slot);
    }
    day = DateTime(day.year, day.month, day.day + 1);
  }
  return out;
}

/// The slot that should be running now but is not recorded yet, or null.
///
/// Only slots after [lastHandled] (started or cancelled before) and after the
/// schedule's `since` count, and a slot is used only if a session from it to
/// now passes the same checks as a hand edit: no overlap with a recorded
/// fast and at most 24 h (so a phone left alone for days does not create a
/// 40-hour session).
DateTime? dueSlot({
  required AutoStartSchedule schedule,
  required DateTime now,
  required DateTime? lastHandled,
  required FastingSession? active,
  required List<FastingSession> completed,
  ImsakFor? imsakFor,
}) {
  if (!schedule.enabled || active != null) return null;
  var from = now.subtract(maxSessionLength);
  for (final bound in [schedule.since, lastHandled]) {
    if (bound != null && bound.isAfter(from)) from = bound;
  }
  final slots = slotsBetween(schedule, from, now, imsakFor: imsakFor);
  for (final slot in slots.reversed) {
    final error = validateSessionTimes(
      start: slot,
      end: null,
      now: now,
      others: completed,
    );
    if (error == null) return slot;
  }
  return null;
}

/// Future slots to announce ahead (about a week), skipping any that fall
/// inside the planned window of the fast running now.
List<DateTime> upcomingSlots({
  required AutoStartSchedule schedule,
  required DateTime now,
  required DateTime? lastHandled,
  required FastingSession? active,
  int days = 8,
  ImsakFor? imsakFor,
}) {
  var from = now;
  if (lastHandled != null && lastHandled.isAfter(from)) from = lastHandled;
  return [
    for (final slot in slotsBetween(
      schedule,
      from,
      now.add(Duration(days: days)),
      imsakFor: imsakFor,
    ))
      if (active == null || !slot.isBefore(active.targetEndAt)) slot,
  ];
}
