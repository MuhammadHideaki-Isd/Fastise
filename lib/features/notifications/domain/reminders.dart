import '../../../shared/utils/formatters.dart';
import '../../fasting/domain/fasting_plan.dart';
import '../../fasting/domain/fasting_session.dart';

/// Which reminders the user wants, and how many minutes ahead to warn.
class ReminderSettings {
  const ReminderSettings({
    this.fastEndingSoon = true,
    this.targetReached = true,
    this.eatingWindowClosing = true,
    this.leadMinutes = defaultLeadMinutes,
  });

  static const defaultLeadMinutes = 30;
  static const leadChoices = [15, 30, 60];

  final bool fastEndingSoon;
  final bool targetReached;
  final bool eatingWindowClosing;
  final int leadMinutes;

  ReminderSettings copyWith({
    bool? fastEndingSoon,
    bool? targetReached,
    bool? eatingWindowClosing,
    int? leadMinutes,
  }) => ReminderSettings(
    fastEndingSoon: fastEndingSoon ?? this.fastEndingSoon,
    targetReached: targetReached ?? this.targetReached,
    eatingWindowClosing: eatingWindowClosing ?? this.eatingWindowClosing,
    leadMinutes: leadMinutes ?? this.leadMinutes,
  );

  Map<String, Object?> toJson() => {
    'fastEndingSoon': fastEndingSoon,
    'targetReached': targetReached,
    'eatingWindowClosing': eatingWindowClosing,
    'leadMinutes': leadMinutes,
  };

  /// Unknown or malformed values fall back to the defaults.
  static ReminderSettings fromJson(Object? json) {
    if (json is! Map) return const ReminderSettings();
    bool flag(String k) => json[k] is bool ? json[k] as bool : true;
    final lead = json['leadMinutes'];
    return ReminderSettings(
      fastEndingSoon: flag('fastEndingSoon'),
      targetReached: flag('targetReached'),
      eatingWindowClosing: flag('eatingWindowClosing'),
      leadMinutes: leadChoices.contains(lead)
          ? lead as int
          : defaultLeadMinutes,
    );
  }
}

enum ReminderKind {
  fastEndingSoon,
  targetReached,
  eatingWindowClosing,
  autoStarted,
  imsak,
  maghrib,
  sunnahTomorrow,
}

/// One notification to show at [at]. Ids are stable (fixed per kind for the
/// running fast, derived from the slot time for auto-starts), so scheduling
/// again replaces the previous one instead of stacking duplicates.
class Reminder {
  const Reminder(
    this.kind,
    this.at,
    this.title,
    this.body, {
    this._id,
    this.autoStartSlot,
  });

  final ReminderKind kind;
  final DateTime at;
  final String title;
  final String body;
  final int? _id;

  /// Set on the "fast started" notification: its Cancel action cancels this
  /// slot.
  final DateTime? autoStartSlot;

  int get id => _id ?? 100 + kind.index;

  /// True for every id Fastise schedules, so stale ones can be cleared.
  static bool isFastiseId(int id) =>
      (id >= 100 && id < 100 + ReminderKind.values.length) || id >= _slotIdBase;

  @override
  String toString() => '$kind@${at.toIso8601String()}';
}

/// The reminders that should be pending right now. Pure: same input, same
/// output, so it is unit-tested without the notification plugin.
///
/// - Running fast: "ends soon" at target - lead, "target reached" at target.
/// - No running fast: "eating window closing" at lastEnd + eatingHours - lead,
///   for the most recent completed session only.
/// Times already in the past are dropped.
List<Reminder> plannedReminders({
  required FastingSession? active,
  required FastingSession? lastCompleted,
  required ReminderSettings settings,
  required DateTime now,
}) {
  final lead = Duration(minutes: settings.leadMinutes);
  final out = <Reminder>[];

  if (active != null) {
    final target = active.targetEndAt;
    final soon = target.subtract(lead);
    if (settings.fastEndingSoon &&
        soon.isAfter(now) &&
        soon.isAfter(active.startAt)) {
      out.add(
        Reminder(
          ReminderKind.fastEndingSoon,
          soon,
          'Fast ends in ${settings.leadMinutes} min',
          'Your ${active.planNameSnapshot} fast reaches its target at '
              '${formatTime(target)}.',
        ),
      );
    }
    if (settings.targetReached && target.isAfter(now)) {
      out.add(
        Reminder(
          ReminderKind.targetReached,
          target,
          'Fasting target reached',
          '${formatDuration(active.plannedDuration)} done. End the fast in '
              'Fastise when you start eating.',
        ),
      );
    }
    return out;
  }

  final end = lastCompleted?.endAt;
  if (settings.eatingWindowClosing && lastCompleted != null && end != null) {
    final eatingHours =
        FastingPlan.byId(lastCompleted.planId)?.eatingHours ??
        (24 - lastCompleted.plannedDuration.inHours).clamp(0, 24);
    final closes = end.add(Duration(hours: eatingHours));
    final warnAt = closes.subtract(lead);
    if (eatingHours > 0 && warnAt.isAfter(now) && warnAt.isAfter(end)) {
      out.add(
        Reminder(
          ReminderKind.eatingWindowClosing,
          warnAt,
          'Eating window closes in ${settings.leadMinutes} min',
          'It closes at ${formatTime(closes)}.',
        ),
      );
    }
  }
  return out;
}

const _slotIdBase = 100000000;

/// Stable id for notification [k] (0 start, 1 ending soon, 2 target) of an
/// auto-start slot: the same slot always maps to the same ids, also in the
/// background isolate that handles Cancel. Fits in a 32-bit int until ~2400.
int slotNotificationId(DateTime slot, int k) {
  final minutes = slot.toUtc().difference(DateTime.utc(2020)).inMinutes;
  return _slotIdBase + minutes * 4 + k;
}

/// Notifications for upcoming auto-start [slots] with [plan] hours: always a
/// "fast started" notice (it carries the Cancel action), plus the usual
/// ending-soon and target reminders when switched on.
List<Reminder> autoStartReminders({
  required List<DateTime> slots,
  required int fastingHours,
  required String planName,
  required ReminderSettings settings,
  ({DateTime end, String name})? Function(DateTime slot)? targetFor,
}) {
  final lead = Duration(minutes: settings.leadMinutes);
  final out = <Reminder>[];
  for (final slot in slots) {
    // Imsak-based slots run to that day's maghrib, not the plan's hours.
    final dusk = targetFor?.call(slot);
    final target = dusk?.end ?? slot.add(Duration(hours: fastingHours));
    final hoursLabel = dusk == null
        ? '$fastingHours h'
        : formatDuration(target.difference(slot));
    final name = dusk?.name ?? planName;
    out.add(
      Reminder(
        ReminderKind.autoStarted,
        slot,
        'Fast started at ${formatTime(slot)}',
        'Your scheduled $name fast is running. Not fasting today? Tap '
            'Cancel and it won’t be saved.',
        id: slotNotificationId(slot, 0),
        autoStartSlot: slot,
      ),
    );
    if (settings.fastEndingSoon) {
      out.add(
        Reminder(
          ReminderKind.fastEndingSoon,
          target.subtract(lead),
          'Fast ends in ${settings.leadMinutes} min',
          'Your $name fast reaches its target at ${formatTime(target)}.',
          id: slotNotificationId(slot, 1),
        ),
      );
    }
    if (settings.targetReached) {
      out.add(
        Reminder(
          ReminderKind.targetReached,
          target,
          'Fasting target reached',
          '$hoursLabel done. End the fast in Fastise when you start eating.',
          id: slotNotificationId(slot, 2),
        ),
      );
    }
  }
  return out;
}
