import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fastise/app/app.dart';
import 'package:fastise/app/theme/app_theme.dart';
import 'package:fastise/features/fasting/application/fasting_controller.dart';
import 'package:fastise/features/insights/application/insights_service.dart';
import 'package:fastise/features/widget/data/home_widget_sync.dart';
import 'package:fastise/shared/widgets/confirmation_dialog.dart';
import 'package:fastise/shared/widgets/editorial_surfaces.dart';
import 'package:fastise/shared/widgets/fasty_mascot.dart';
import 'package:fastise/shared/widgets/motion_primitives.dart';

void main() {
  testWidgets(
    'Withings+ Constellation Home renders bokeh ring, Following Bento tiles, Quick log, and Weight sparkline',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final insights = InsightsService(prefs: prefs);
      await insights.setWeightEnabled(true);
      await insights.addEntry(DateTime(2026, 3, 1), 72.6);
      await insights.addEntry(DateTime(2026, 3, 2), 72.2);

      final controller = FastingController(clock: () => DateTime(2026, 3, 2, 9));
      await tester.pumpWidget(
        FastiseApp(controller: controller, insights: insights),
      );
      await tester.pumpAndSettle();

      expect(find.text('Fastise+'), findsOneWidget);
      expect(find.text('Monday, 2 Mar'), findsOneWidget);
      expect(find.text('Ready · 16h'), findsOneWidget);
      expect(find.byTooltip('View fasting trends'), findsNothing);
      expect(find.text('Following'), findsOneWidget);
      expect(find.text('0 of 8'), findsOneWidget);
      expect(find.byIcon(Icons.water_drop_rounded), findsOneWidget);
      expect(find.byIcon(Icons.favorite_rounded), findsNothing);
      expect(find.text('MEASUREMENTS'), findsOneWidget);

      // Tapping the Water Following Bento tile increments water & updates count.
      await tester.ensureVisible(find.text('0 of 8'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('0 of 8'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 8'), findsOneWidget);
      expect(controller.todayWaterMl, 250);

      // Quick log (+) opens the Withings quick actions sheet and logs another cup.
      await tester.scrollUntilVisible(
        find.byTooltip('Quick log'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byTooltip('Quick log'));
      await tester.pumpAndSettle();
      expect(find.text('Quick actions'), findsOneWidget);
      await tester.tap(find.text('Add +250 ml hydration'));
      await tester.pumpAndSettle();
      expect(controller.todayWaterMl, 500);
      expect(find.text('2 of 8'), findsOneWidget);

      // Weight sparkline card appears automatically when weight is enabled.
      await tester.scrollUntilVisible(find.text('72.2 kg'), 200);
      expect(find.text('Weight'), findsOneWidget);
      expect(find.text('72.2 kg'), findsOneWidget);
    },
  );

  testWidgets('enableAmbientLoop drives continuous bokeh shimmer without errors', (
    tester,
  ) async {
    final controller = FastingController(clock: () => DateTime(2026, 3, 2, 9));
    await tester.pumpWidget(
      FastiseApp(controller: controller, enableAmbientLoop: true),
    );

    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('confirmation dialog animates in and returns user selection', (
    tester,
  ) async {
    bool? confirmed;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async {
                  confirmed = await showConfirmationDialog(
                    context,
                    title: 'End this fast?',
                    message: 'Session will be saved.',
                    confirmLabel: 'End session',
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('End this fast?'), findsOneWidget);

    await tester.pumpAndSettle();
    await tester.tap(find.text('End session'));
    await tester.pumpAndSettle();

    expect(confirmed, isTrue);
    expect(find.text('End this fast?'), findsNothing);
  });

  testWidgets('interactive FastyMascot cheers on tap and settles cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Center(
            child: FastyMascot(
              mood: WidgetMood.idle,
              size: 64,
              interactive: true,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(FastyMascot));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    // Must settle without hanging timers.
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('motion primitives respect system reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: const Scaffold(
          body: Column(
            children: [
              StaggeredEntrance(index: 2, child: Text('Instant item')),
              SizedBox(
                width: 240,
                child: AnimatedSplitBar(primaryFlex: 16, secondaryFlex: 8),
              ),
            ],
          ),
        ),
      ),
    );

    // With reduced motion enabled, no Opacity wrapper is left active at frame 0.
    expect(find.text('Instant item'), findsOneWidget);
    expect(find.byType(Opacity), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'finger-origin constellation ripple, interactive Progress bar inspection, and EditorialIconBadges work cleanly',
    (tester) async {
      var clock = DateTime(2026, 3, 2, 8);
      final controller = FastingController(clock: () => clock);
      controller.startFasting();
      clock = clock.add(const Duration(hours: 16));
      controller.endFasting();
      clock = clock.add(const Duration(hours: 8));

      await tester.pumpWidget(FastiseApp(controller: controller));
      await tester.pumpAndSettle();

      // Tap the constellation ring off-center (3 o'clock quadrant) to fire finger-origin shockwave.
      final targetLabel = tester.getCenter(find.text('16 h'));
      await tester.tapAt(targetLabel + const Offset(72, 12));
      await tester.pump(const Duration(milliseconds: 240));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();

      // Open Progress tab -> verify Bento icons & tap a daily bar to inspect.
      await tester.tap(find.text('Progress'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
      expect(find.textContaining('tap any bar to inspect'), findsOneWidget);

      await tester.tap(find.text('Peak 16h'));
      await tester.pumpAndSettle();

      // Open Profile tab -> verify EditorialIconBadges render across sections.
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(
        find.byType(EditorialIconBadge),
        findsAtLeastNWidgets(3),
      );
    },
  );
}
