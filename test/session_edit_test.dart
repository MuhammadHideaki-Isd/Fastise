import 'package:flutter_test/flutter_test.dart';

import 'package:fastise/features/fasting/application/fasting_controller.dart';
import 'package:fastise/features/fasting/domain/fasting_session.dart';
import 'package:fastise/features/fasting/domain/fasting_stats.dart';
import 'package:fastise/features/fasting/domain/session_edit.dart';

FastingSession _done(String id, DateTime start, DateTime end) => FastingSession(
  id: id,
  planId: '16-8',
  planNameSnapshot: '16:8',
  startAt: start,
  plannedDurationMinutes: 16 * 60,
).complete(end);

void main() {
  final now = DateTime(2026, 1, 10, 12);
  final mon = _done('mon', DateTime(2026, 1, 5, 20), DateTime(2026, 1, 6, 12));
  final wed = _done('wed', DateTime(2026, 1, 7, 20), DateTime(2026, 1, 8, 12));

  group('validateSessionTimes', () {
    SessionEditError? check(DateTime start, DateTime? end) =>
        validateSessionTimes(
          start: start,
          end: end,
          now: now,
          others: [mon, wed],
        );

    test('accepts valid times', () {
      expect(check(DateTime(2026, 1, 8, 20), DateTime(2026, 1, 9, 12)), isNull);
    });

    test('end must be after start', () {
      expect(
        check(DateTime(2026, 1, 9, 12), DateTime(2026, 1, 9, 12)),
        SessionEditError.endBeforeStart,
      );
      expect(
        check(DateTime(2026, 1, 9, 12), DateTime(2026, 1, 9, 11)),
        SessionEditError.endBeforeStart,
      );
    });

    test('no future times', () {
      expect(
        check(DateTime(2026, 1, 9, 20), DateTime(2026, 1, 10, 13)),
        SessionEditError.inFuture,
      );
      expect(check(DateTime(2026, 1, 10, 13), null), SessionEditError.inFuture);
    });

    test('at most 24 hours, exactly 24 h is allowed', () {
      expect(check(DateTime(2026, 1, 8, 12), DateTime(2026, 1, 9, 12)), isNull);
      expect(
        check(DateTime(2026, 1, 8, 12), DateTime(2026, 1, 9, 12, 1)),
        SessionEditError.tooLong,
      );
    });

    test('no overlap, but touching end-to-start is fine', () {
      expect(
        check(DateTime(2026, 1, 6, 11), DateTime(2026, 1, 6, 18)),
        SessionEditError.overlaps,
      );
      expect(check(DateTime(2026, 1, 6, 12), DateTime(2026, 1, 6, 18)), isNull);
    });

    test('a running session counts up to now', () {
      final running = FastingSession(
        id: 'run',
        planId: '16-8',
        planNameSnapshot: '16:8',
        startAt: DateTime(2026, 1, 10, 8),
        plannedDurationMinutes: 960,
      );
      expect(
        validateSessionTimes(
          start: DateTime(2026, 1, 10, 9),
          end: DateTime(2026, 1, 10, 10),
          now: now,
          others: [running],
        ),
        SessionEditError.overlaps,
      );
    });
  });

  group('FastingController edits', () {
    late DateTime clock;
    late FastingController c;

    setUp(() {
      clock = DateTime(2026, 1, 10, 6);
      c = FastingController(clock: () => clock);
    });

    test('editing the running start moves its target', () {
      c.startFasting();
      expect(c.editActiveStart(DateTime(2026, 1, 9, 20)), isNull);
      expect(c.activeSession!.startAt, DateTime(2026, 1, 9, 20));
      expect(c.activeSession!.targetEndAt, DateTime(2026, 1, 10, 12));
      expect(c.activeSession!.edited, isTrue);
    });

    test('running start: rejected edits change nothing', () {
      c.startFasting();
      final before = c.activeSession!.startAt;
      expect(
        c.editActiveStart(DateTime(2026, 1, 9, 5)),
        SessionEditError.tooLong,
      );
      expect(c.activeSession!.startAt, before);
      expect(c.activeSession!.edited, isFalse);
    });

    test('editing history recalculates stats and keeps order', () {
      clock = DateTime(2026, 1, 5, 20);
      c.startFasting();
      clock = DateTime(2026, 1, 6, 10);
      c.endFasting(); // 14 h
      clock = DateTime(2026, 1, 7, 20);
      c.startFasting();
      clock = DateTime(2026, 1, 8, 12);
      c.endFasting(); // 16 h
      final older = c.sessions.last;
      expect(statsFor(c.sessions).total, const Duration(hours: 30));

      clock = DateTime(2026, 1, 10, 6);
      expect(
        c.editSession(older.id, older.startAt, DateTime(2026, 1, 6, 12)),
        isNull,
      );
      expect(statsFor(c.sessions).total, const Duration(hours: 32));
      expect(c.sessions.last.edited, isTrue);
      expect(c.sessions.first.edited, isFalse);

      // Moving the older one after the newer one re-sorts newest first.
      expect(
        c.editSession(
          older.id,
          DateTime(2026, 1, 9, 6),
          DateTime(2026, 1, 9, 20),
        ),
        isNull,
      );
      expect(c.sessions.first.id, older.id);
    });

    test('history edit cannot overlap the running fast', () {
      clock = DateTime(2026, 1, 8, 20);
      c.startFasting();
      clock = DateTime(2026, 1, 9, 12);
      c.endFasting();
      clock = DateTime(2026, 1, 9, 20);
      c.startFasting();
      clock = DateTime(2026, 1, 10, 6);
      final id = c.sessions.single.id;
      expect(
        c.editSession(id, DateTime(2026, 1, 9, 6), DateTime(2026, 1, 9, 21)),
        SessionEditError.overlaps,
      );
    });
  });

  test('edited flag survives save and load; old data reads as not edited', () {
    final edited = mon.withTimes(
      start: DateTime(2026, 1, 5, 19),
      end: DateTime(2026, 1, 6, 12),
    );
    final back = FastingSession.tryFromJson(edited.toJson())!;
    expect(back.edited, isTrue);
    expect(back.actualDuration, const Duration(hours: 17));

    final legacy = Map<String, Object?>.from(mon.toJson())..remove('edited');
    expect(FastingSession.tryFromJson(legacy)!.edited, isFalse);
  });
}
