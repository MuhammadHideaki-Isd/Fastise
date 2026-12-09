import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fastise/app/app.dart';
import 'package:fastise/features/fasting/application/fasting_controller.dart';
import 'package:fastise/features/fasting/domain/fasting_session.dart';
import 'package:fastise/features/insights/application/insights_service.dart';
import 'package:fastise/features/insights/domain/insights.dart';

FastingSession _done(DateTime start, int hours) => FastingSession(
  id: '$start',
  planId: '16-8',
  planNameSnapshot: '16:8',
  startAt: start,
  plannedDurationMinutes: 960,
).complete(start.add(Duration(hours: hours)));

void main() {
  group('target weight floor (BMI 18.5)', () {
    test('computed from height and rounded up', () {
      expect(minTargetKg(170), 53.5); // 18.5 × 1.70² = 53.465
      expect(minTargetKg(160), 47.4); // 47.36
      expect(minTargetKg(180), 60.0); // 59.94
    });

    test('below the floor is refused with a neutral message', () {
      expect(validateTarget(53.5, 170), isNull);
      final msg = validateTarget(53.4, 170)!;
      expect(msg, contains('53.5 kg'));
      expect(msg.toLowerCase(), isNot(contains('underweight')));
      expect(validateTarget(null, 170), isNull, reason: 'target is optional');
    });

    test('height and weight ranges', () {
      expect(validateHeight(99), isNotNull);
      expect(validateHeight(170), isNull);
      expect(validateHeight(null), isNotNull);
      expect(validateWeight(19.9), isNotNull);
      expect(validateWeight(72.4), isNull);
    });
  });

  group('month', () {
    final sessions = [
      _done(DateTime(2026, 3, 1, 20), 16),
      _done(DateTime(2026, 3, 3, 20), 14),
      _done(DateTime(2026, 2, 27, 20), 16), // other month
    ];

    test('summary counts sessions by start date', () {
      final s = monthSummary(sessions, 2026, 3);
      expect(s.count, 2);
      expect(s.total, const Duration(hours: 30));
      expect(s.average, const Duration(hours: 15));
      expect(s.fastedDays, {1, 3});
      expect(monthSummary(const [], 2026, 3).average, isNull);
    });

    test('plan result: planned days and how many were fasted', () {
      final r = planResult(
        plannedKeys: {'2026-03-01', '2026-03-02', '2026-03-05', '2026-04-01'},
        summary: monthSummary(sessions, 2026, 3),
        year: 2026,
        month: 3,
      );
      expect(r.planned, 3);
      expect(r.fasted, 1);
    });

    test('date keys round-trip and reject bad dates', () {
      expect(dateKey(DateTime(2026, 3, 5)), '2026-03-05');
      expect(parseDateKey('2026-03-05'), DateTime(2026, 3, 5));
      expect(parseDateKey('2026-02-30'), isNull);
      expect(daysInMonth(2028, 2), 29);
    });
  });

  group('InsightsService', () {
    Future<InsightsService> fresh() async {
      SharedPreferences.setMockInitialValues({});
      return InsightsService(prefs: await SharedPreferences.getInstance());
    }

    test('weight tracking is off by default', () async {
      final s = await fresh();
      expect(s.weightEnabled, isFalse);
      expect(s.entries, isEmpty);
    });

    test('target needs a height and respects the floor', () async {
      final s = await fresh();
      expect(await s.setTarget(60), isNotNull);
      expect(await s.setHeight(170), isNull);
      expect(await s.setTarget(50), contains('53.5'));
      expect(s.targetKg, isNull);
      expect(await s.setTarget(58), isNull);
      // A new height that no longer allows the target clears it.
      expect(await s.setHeight(180), isNull);
      expect(s.targetKg, isNull);
    });

    test('one entry per day, kept after a restart, cleared by reset', () async {
      final s = await fresh();
      await s.addEntry(DateTime(2026, 3, 1), 72.4);
      await s.addEntry(DateTime(2026, 3, 1, 21), 72.0);
      await s.addEntry(DateTime(2026, 2, 20), 73.1);
      expect(s.entries.map((e) => e.kg), [73.1, 72.0]);
      expect(await s.addEntry(DateTime(2026, 3, 2), 5), isNotNull);

      final reloaded = InsightsService(
        prefs: await SharedPreferences.getInstance(),
      );
      expect(reloaded.latest!.kg, 72.0);

      await reloaded.togglePlanned(DateTime(2026, 3, 9));
      await reloaded.clearAll();
      final after = InsightsService(
        prefs: await SharedPreferences.getInstance(),
      );
      expect(after.entries, isEmpty);
      expect(after.plannedDays, isEmpty);
    });
  });

  testWidgets('turning weight on shows the full health note first', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final insights = InsightsService(prefs: prefs);
    await t.pumpWidget(
      FastiseApp(controller: FastingController(), insights: insights),
    );
    await t.tap(find.text('Profile').last);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Track weight'), 200);
    await t.tap(find.text('Track weight'));
    await t.pumpAndSettle();

    final note = find.textContaining('talk to a qualified healthcare');
    expect(note, findsOneWidget);
    final text = (t.widget<Text>(note)).data!;
    for (final condition in [
      'medical condition',
      'pregnant or breastfeeding',
      'history of eating disorders',
      'still growing',
    ]) {
      expect(text, contains(condition));
    }

    await t.tap(find.text('Not now'));
    await t.pumpAndSettle();
    expect(insights.weightEnabled, isFalse);

    await t.tap(find.text('Track weight'));
    await t.pumpAndSettle();
    await t.tap(find.text('Turn on'));
    await t.pumpAndSettle();
    expect(insights.weightEnabled, isTrue);
    expect(find.text('Weight'), findsOneWidget);
  });
}
