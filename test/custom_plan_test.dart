import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fastise/features/fasting/application/fasting_controller.dart';
import 'package:fastise/features/fasting/application/fasting_scope.dart';
import 'package:fastise/features/fasting/data/fasting_repository.dart';
import 'package:fastise/features/fasting/domain/fasting_plan.dart';
import 'package:fastise/features/fasting/presentation/plan_selection_screen.dart';

void main() {
  group('FastingPlan.custom', () {
    test('accepts 12 to 23 fasting hours only', () {
      expect(FastingPlan.custom(11), isNull);
      expect(FastingPlan.custom(24), isNull);
      expect(FastingPlan.custom(12)!.eatingHours, 12);
      final p = FastingPlan.custom(23)!;
      expect(p.name, '23:1');
      expect(p.fastingHours + p.eatingHours, 24);
      expect(p.isCustom, isTrue);
    });

    test('byId restores custom plans and rejects bad ids', () {
      expect(FastingPlan.byId('custom-17')!.fastingHours, 17);
      expect(FastingPlan.byId('custom-24'), isNull);
      expect(FastingPlan.byId('custom-x'), isNull);
      expect(FastingPlan.byId('16-8')!.isCustom, isFalse);
    });

    test('a custom plan survives an app restart', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      FastingController(
        repository: FastingRepository(prefs),
      ).selectPlan(FastingPlan.custom(19)!);
      await pumpEventQueue();
      final reloaded = FastingController(repository: FastingRepository(prefs));
      expect(reloaded.selectedPlan.id, 'custom-19');
      expect(reloaded.selectedPlan.eatingHours, 5);
    });
  });

  testWidgets('custom card: stepper stays within 12–23 and saves', (t) async {
    final controller = FastingController();
    await t.pumpWidget(
      FastingScope(
        controller: controller,
        child: const MaterialApp(home: PlanSelectionScreen()),
      ),
    );

    await t.scrollUntilVisible(find.text('Custom · 17:7'), 200);
    await t.tap(find.text('Custom · 17:7'));
    await t.pump();
    for (var i = 0; i < 10; i++) {
      await t.ensureVisible(find.byTooltip('More hours'));
      await t.tap(find.byTooltip('More hours'));
      await t.pump();
    }
    expect(find.text('Custom · 23:1'), findsOneWidget);
    final more = t.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.add_rounded),
        matching: find.byType(IconButton),
      ),
    );
    expect(more.onPressed, isNull);

    await t.tap(find.byTooltip('Fewer hours'));
    await t.pump();
    await t.tap(find.text('Save Plan'));
    await t.pumpAndSettle();
    expect(controller.selectedPlan.id, 'custom-22');
  });
}
