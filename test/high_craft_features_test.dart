import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fastise/app/app.dart';
import 'package:fastise/features/fasting/application/fasting_controller.dart';
import 'package:fastise/features/fasting/data/fasting_repository.dart';
import 'package:fastise/features/fasting/domain/fasting_plan.dart';

void main() {
  test('custom fasting plans round-trip through FastingPlan.byId and repo', () async {
    final custom15 = FastingPlan.custom(15)!;
    expect(custom15.id, 'custom-15');
    expect(custom15.name, '15:9');
    expect(custom15.fastingHours, 15);
    expect(custom15.eatingHours, 9);
    expect(custom15.isCustom, isTrue);
    expect(FastingPlan.byId('custom-15')?.name, '15:9');
    expect(FastingPlan.byId('custom-99'), isNull);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = FastingController(repository: FastingRepository(prefs));
    c.selectPlan(custom15);
    await pumpEventQueue();

    final reopened = FastingController(repository: FastingRepository(prefs));
    expect(reopened.selectedPlan.id, 'custom-15');
    expect(reopened.selectedPlan.fastingHours, 15);
  });

  test('adjustActiveStartTime updates elapsed time and clamps bounds', () {
    var clock = DateTime(2026, 11, 27, 10, 0);
    final c = FastingController(clock: () => clock);
    c.startFasting();

    // Move start back by 2 hours
    c.adjustActiveStartTime(DateTime(2026, 11, 27, 8, 0));
    expect(c.activeSession!.elapsed(clock), const Duration(hours: 2));

    // Future time clamps to now
    c.adjustActiveStartTime(DateTime(2026, 11, 27, 14, 0));
    expect(c.activeSession!.startAt, clock);
  });

  test('daily water tracker persists per day and resets on a new day', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var clock = DateTime(2026, 11, 27, 9);
    final c = FastingController(
      clock: () => clock,
      repository: FastingRepository(prefs),
    );

    expect(c.todayWaterMl, 0);
    c.addWater(250);
    c.addWater(500);
    expect(c.todayWaterMl, 750);
    await pumpEventQueue();

    // Reopen same day -> restored
    final sameDay = FastingController(
      clock: () => clock,
      repository: FastingRepository(prefs),
    );
    expect(sameDay.todayWaterMl, 750);

    // Next calendar day -> resets cleanly to 0
    clock = DateTime(2026, 11, 28, 8);
    expect(sameDay.todayWaterMl, 0);
  });

  test('deleteSession removes a single session while preserving others', () {
    var clock = DateTime(2026, 11, 25, 8);
    final c = FastingController(clock: () => clock);

    c.startFasting();
    clock = clock.add(const Duration(hours: 14));
    final first = c.endFasting()!;

    clock = clock.add(const Duration(hours: 10));
    c.startFasting();
    clock = clock.add(const Duration(hours: 16));
    final second = c.endFasting()!;

    expect(c.sessions, hasLength(2));
    expect(c.deleteSession(first.id), isTrue);
    expect(c.sessions.map((s) => s.id), [second.id]);
  });

  testWidgets('hydration, demo seed, single-delete, and adjust-start UI work', (
    tester,
  ) async {
    var clock = DateTime(2026, 11, 27, 12, 0);
    final c = FastingController(clock: () => clock);

    await tester.pumpWidget(FastiseApp(controller: c));

    // Tap +250 ml on Home hydration card
    await tester.scrollUntilVisible(find.text('250 ml'), 200);
    await tester.tap(find.text('250 ml'));
    await tester.pump();
    expect(find.text('250 / 2000 ml'), findsOneWidget);

    // Load sample demo data from Profile
    await tester.tap(find.text('Profile'));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Load sample data (Demo)'), 200);
    await tester.ensureVisible(find.text('Load sample data (Demo)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Load sample data (Demo)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Load demo'));
    await tester.pumpAndSettle();
    expect(c.sessions, hasLength(6));

    // Delete one session from History detail sheet
    await tester.tap(find.text('History'));
    await tester.pump();
    await tester.tap(find.textContaining('16 h').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete session'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(c.sessions, hasLength(5));

    // Start a fast and adjust start time from Home hero metric
    await tester.tap(find.text('Home'));
    await tester.pump();
    await tester.ensureVisible(find.text('Start Fasting'));
    await tester.pump();
    await tester.tap(find.text('Start Fasting'));
    await tester.pump();
    await tester.ensureVisible(find.text('Started'));
    await tester.pump();
    await tester.tap(find.text('Started'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Adjust start time'), findsOneWidget);
    await tester.tap(find.text('-1 h'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(c.activeSession!.elapsed(clock), const Duration(hours: 1));

    await tester.pumpWidget(const SizedBox());
  });
}
