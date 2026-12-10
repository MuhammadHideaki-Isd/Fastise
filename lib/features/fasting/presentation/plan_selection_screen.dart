import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../shared/widgets/ambient_canvas.dart';
import '../../../shared/widgets/editorial_surfaces.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../application/fasting_controller.dart';
import '../application/fasting_scope.dart';
import '../domain/fasting_plan.dart';

class PlanSelectionScreen extends StatefulWidget {
  const PlanSelectionScreen({super.key});

  @override
  State<PlanSelectionScreen> createState() => _PlanSelectionScreenState();
}

class _PlanSelectionScreenState extends State<PlanSelectionScreen> {
  FastingPlan? _selected;
  int? _customHours;

  void _save(FastingController controller, FastingPlan plan) {
    controller.selectPlan(plan);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final controller = FastingScope.of(context);
    final selected = _selected ?? controller.selectedPlan;
    final theme = Theme.of(context);
    final customHours =
        _customHours ??
        (controller.selectedPlan.isCustom
            ? controller.selectedPlan.fastingHours
            : 17);
    final custom = FastingPlan.custom(customHours)!;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Fasting plan'),
      ),
      extendBodyBehindAppBar: false,
      body: AmbientBackdrop(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      children: [
                        Text(
                          'Choose your fasting plan',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontFamily: AppColors.fontDisplay,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Pick a schedule to track. A plan change applies to '
                          'your next session, not one that is already running.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.48,
                          ),
                        ),
                        const SizedBox(height: 18),
                        for (final plan in FastingPlan.presets) ...[
                          _PlanCard(
                            plan: plan,
                            selected: plan.id == selected.id,
                            onTap: () => setState(() => _selected = plan),
                          ),
                          const SizedBox(height: 10),
                        ],
                        _PlanCard(
                          plan: custom,
                          title: 'Custom · ${custom.name}',
                          selected: selected.isCustom,
                          onTap: () => setState(() => _selected = custom),
                          footer: selected.isCustom
                              ? _HoursStepper(
                                  hours: customHours,
                                  onChanged: (h) => setState(() {
                                    _customHours = h;
                                    _selected = FastingPlan.custom(h);
                                  }),
                                )
                              : null,
                        ),
                        const SizedBox(height: 16),
                        EditorialCard(
                          radius: 18,
                          showShadow: false,
                          padding: const EdgeInsets.all(15),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const EditorialIconBadge(
                                icon: Icons.info_outline_rounded,
                                accent: AppColors.accentWarm,
                                backgroundColor: AppColors.accentWarmSoft,
                                size: 32,
                                iconSize: 16,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Fastise is a tracking tool, not '
                                  'medical advice. Fasting may not be suitable '
                                  'for everyone. Consult a qualified healthcare '
                                  'professional if you are unsure whether '
                                  'fasting is appropriate for you.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                    height: 1.48,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: TactileScale(
                        child: FilledButton(
                          onPressed: () => _save(controller, selected),
                          child: const Text('Save Plan'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.selected,
    required this.onTap,
    this.title,
    this.footer,
  });

  final FastingPlan plan;
  final bool selected;
  final VoidCallback onTap;

  /// Defaults to the plan name.
  final String? title;

  /// Extra controls under the bar (the custom hours stepper).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      selected: selected,
      child: TactileScale(
        pressedScale: 0.985,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceElevated : AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.6 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? AppColors.primary.withValues(alpha: 0.10)
                    : AppColors.shadow,
                blurRadius: selected ? 14 : 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(22),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 15,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        EditorialIconBadge(
                          icon: plan.isCustom
                              ? Icons.tune_rounded
                              : Icons.timelapse_rounded,
                          accent: selected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          backgroundColor: selected
                              ? AppColors.primarySoft
                              : AppColors.surfaceSubtle,
                          size: 36,
                          iconSize: 18,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title ?? plan.name,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontFamily: AppColors.fontDisplay,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? AppColors.primaryBright
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${plan.fastingHours} h fasting · '
                                '${plan.eatingHours} h eating window',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (selected)
                          TweenAnimationBuilder<double>(
                            key: const ValueKey('selected-pill'),
                            tween: Tween<double>(
                              begin: AppMotion.reduceMotion(context)
                                  ? 1.0
                                  : 0.86,
                              end: 1.0,
                            ),
                            duration: AppMotion.resolve(
                              context,
                              AppMotion.short,
                            ),
                            curve: AppMotion.gentleSpring,
                            builder: (context, scale, child) =>
                                Transform.scale(scale: scale, child: child),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: AppColors.onPrimary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Selected',
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: AppColors.onPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.borderHighlight,
                                width: 2,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    AnimatedSplitBar(
                      primaryFlex: plan.fastingHours,
                      secondaryFlex: plan.eatingHours,
                      height: 6,
                      gap: 4,
                    ),
                    if (footer != null)
                      StaggeredEntrance(
                        offset: const Offset(0, 6),
                        duration: AppMotion.short,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: footer!,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// −/+ for custom fasting hours, limited to 12–23.
class _HoursStepper extends StatelessWidget {
  const _HoursStepper({required this.hours, required this.onChanged});

  final int hours;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            'Fasting hours (${FastingPlan.customMinHours}–'
            '${FastingPlan.customMaxHours})',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        IconButton.outlined(
          tooltip: 'Fewer hours',
          onPressed: hours > FastingPlan.customMinHours
              ? () => onChanged(hours - 1)
              : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        SizedBox(
          width: 52,
          child: Text(
            '$hours h',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontFamily: AppColors.fontDisplay,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        IconButton.outlined(
          tooltip: 'More hours',
          onPressed: hours < FastingPlan.customMaxHours
              ? () => onChanged(hours + 1)
              : null,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}
