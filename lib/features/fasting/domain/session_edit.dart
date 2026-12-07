import 'fasting_session.dart';

/// Why a corrected start/end time is refused.
enum SessionEditError {
  endBeforeStart('The end has to be after the start.'),
  inFuture('Times can’t be in the future.'),
  overlaps('This overlaps another session in your history.'),
  tooLong('A session can be at most 24 hours long.');

  const SessionEditError(this.message);
  final String message;
}

const maxSessionLength = Duration(hours: 24);

/// Checks hand-corrected times. [end] is null for the running session, which
/// then counts up to [now]. [others] are every other session (completed, and
/// the running one when editing a completed session); a running one ends at
/// [now]. Returns null when the times are valid.
SessionEditError? validateSessionTimes({
  required DateTime start,
  required DateTime? end,
  required DateTime now,
  required Iterable<FastingSession> others,
}) {
  if (start.isAfter(now) || (end != null && end.isAfter(now))) {
    return SessionEditError.inFuture;
  }
  if (end != null && !end.isAfter(start)) {
    return SessionEditError.endBeforeStart;
  }
  final effectiveEnd = end ?? now;
  if (effectiveEnd.difference(start) > maxSessionLength) {
    return SessionEditError.tooLong;
  }
  for (final o in others) {
    final oEnd = o.endAt ?? now;
    // Half-open intervals: one session may start exactly when another ends.
    if (start.isBefore(oEnd) && o.startAt.isBefore(effectiveEnd)) {
      return SessionEditError.overlaps;
    }
  }
  return null;
}
