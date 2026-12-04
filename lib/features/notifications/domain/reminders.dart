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

enum ReminderKind { fastEndingSoon, targetReached, eatingWindowClosing }

/// One notification to show at [at]. Ids are fixed per kind, so scheduling
/// again replaces the previous one instead of stacking duplicates.
class Reminder {
  const Reminder(this.kind, this.at, this.title, this.body);

  final ReminderKind kind;
  final DateTime at;
  final String title;
  final String body;

  int get id => 100 + kind.index;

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
