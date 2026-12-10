import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_page_route.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/fasty_mascot.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../../fasting/application/fasting_controller.dart';
import '../../fasting/application/fasting_scope.dart';
import '../../fasting/domain/fasting_stats.dart';
import '../../fasting/presentation/plan_selection_screen.dart';
import '../../fasting/presentation/session_summary_screen.dart';
import '../../insights/application/insights_service.dart';
import '../../insights/presentation/month_screen.dart';
import '../../insights/presentation/weight_screen.dart';
import '../../ramadan/application/ramadan_service.dart';
import '../../widget/data/home_widget_sync.dart';
import 'widgets/fasting_hero_card.dart';
import 'widgets/ramadan_card.dart';
import 'widgets/water_tracker_card.dart';
import 'widgets/withings_metric_cards.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onProfileTap,
    this.onProgressTap,
    this.onHistoryTap,
  });

  final VoidCallback onProfileTap;
  final VoidCallback? onProgressTap;
  final VoidCallback? onHistoryTap;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openPlanSelection() async {
    await Navigator.of(context).push(
      AppPageRoute<void>(builder: (_) => const PlanSelectionScreen()),
    );
    if (mounted &&
        _scrollController.hasClients &&
        _scrollController.offset > 0) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _openWeight() async {
    await Navigator.of(
      context,
    ).push(AppPageRoute<void>(builder: (_) => const WeightScreen()));
  }

  Future<void> _openMonthOverview() async {
    await Navigator.of(
      context,
    ).push(AppPageRoute<void>(builder: (_) => const MonthScreen()));
  }

  Future<void> _showFocusInfoSheet() async {
    final reduceMotion = AppMotion.reduceMotion(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : AppMotion.medium,
        reverseDuration: reduceMotion ? Duration.zero : AppMotion.short,
        curve: AppMotion.standard,
        reverseCurve: AppMotion.exit,
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'About Fasting Focus',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontFamily: AppColors.fontDisplay,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Each particle around your constellation ring represents '
                  'progress across your selected fasting window. Tap the ring '
                  'anytime to send a ripple wave across the constellation.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Your timer always calculates elapsed time from your real '
                  'start timestamp — even if your phone restarts — and all '
                  'records stay 100% private on this device.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.48,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showQuickLogSheet(
    FastingController controller,
    InsightsService? insights,
  ) async {
    final reduceMotion = AppMotion.reduceMotion(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : AppMotion.medium,
        reverseDuration: reduceMotion ? Duration.zero : AppMotion.short,
        curve: AppMotion.standard,
        reverseCurve: AppMotion.exit,
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final fasting = controller.isFasting;
        final plan = controller.selectedPlan;

        Widget quickTile({
          required IconData icon,
          required String title,
          required String subtitle,
          required VoidCallback onTap,
          Color accent = AppColors.primary,
          Color accentSoft = AppColors.primarySoft,
        }) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: accentSoft,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: accent.withValues(alpha: 0.30),
                            ),
                          ),
                          child: Icon(icon, size: 17, color: accent),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontFamily: AppColors.fontDisplay,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quick actions',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontFamily: AppColors.fontDisplay,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Log a measurement or adjust your schedule.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                quickTile(
                  icon: fasting
                      ? Icons.stop_circle_outlined
                      : Icons.play_circle_outline_rounded,
                  title: fasting ? 'End active fast' : 'Start a new fast',
                  subtitle: fasting
                      ? 'Save your current session to history'
                      : 'Begin a ${plan.name} session right now',
                  accent: fasting ? AppColors.accentWarm : AppColors.primary,
                  accentSoft: fasting
                      ? AppColors.accentWarmSoft
                      : AppColors.primarySoft,
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    if (!fasting) {
                      controller.startFasting();
                      return;
                    }
                    final confirmed = await showConfirmationDialog(
                      context,
                      title: 'End this fast?',
                      message: controller.activeRunsTooLong
                          ? 'This fast ran over 24 hours, so it is saved as '
                                '24 hours. You can correct the end time in '
                                'History.'
                          : 'Your session will be saved with its actual '
                                'duration.',
                      confirmLabel: 'End session',
                      cancelLabel: 'Keep fasting',
                    );
                    if (!confirmed || !mounted) return;
                    final done = controller.endFasting();
                    if (done == null) return;
                    await Navigator.of(context).push(
                      AppPageRoute<void>(
                        builder: (_) => SessionSummaryScreen(session: done),
                      ),
                    );
                  },
                ),
                quickTile(
                  icon: Icons.water_drop_rounded,
                  title: 'Add +250 ml hydration',
                  subtitle:
                      'Today: ${controller.todayWaterMl} / ${FastingController.dailyWaterGoalMl} ml',
                  accent: AppColors.water,
                  accentSoft: AppColors.waterSoft,
                  onTap: () {
                    controller.addWater(250);
                    Navigator.of(sheetContext).pop();
                  },
                ),
                quickTile(
                  icon: Icons.schedule_rounded,
                  title: 'Switch fasting schedule',
                  subtitle:
                      'Current plan: ${plan.name} (${plan.fastingHours}h fast)',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openPlanSelection();
                  },
                ),
                if (insights != null && insights.weightEnabled)
                  quickTile(
                    icon: Icons.monitor_weight_outlined,
                    title: 'Log body weight',
                    subtitle: insights.latest == null
                        ? 'Record your first entry'
                        : 'Latest: ${insights.latest!.kg.toStringAsFixed(1)} kg',
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _openWeight();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = FastingScope.of(context);
    final insights = InsightsScope.maybeOf(context);
    final ramadan = RamadanScope.maybeOf(context);
    final plan = controller.selectedPlan;
    final recent = controller.sessions.take(3).toList();
    final now = controller.now();
    final weekStart = startOfWeek(now);
    final weekSessions = sessionsSince(controller.sessions, weekStart);
    final weekStats = statsFor(weekSessions);
    final isFasting = controller.isFasting;
    final reached =
        isFasting && controller.activeSession!.reachedTarget(now);
    final showWeight = insights != null && insights.weightEnabled;
    final ramadanActive =
        ramadan != null &&
        ramadan.city != null &&
        ramadan.settings.ramadanMode;
    final snapshot = WidgetSnapshot.fromController(controller);
    final waterCups = (controller.todayWaterMl / 250).floor().clamp(0, 8);
    final dateLabel = formatDate(now, full: true);
    final progressPct = isFasting
        ? (controller.activeSession!.progress(now).clamp(0.0, 1.0) * 100)
              .round()
        : 0;

    final String shortStatus;
    if (reached) {
      shortStatus = 'Goal · 100%';
    } else if (isFasting) {
      shortStatus = 'Live · $progressPct%';
    } else if (weekStats.count > 0) {
      final wkHours = (weekStats.total.inMinutes / 60).toStringAsFixed(1);
      shortStatus = '${weekStats.count}x · ${wkHours}h wk';
    } else {
      shortStatus = 'Ready · ${plan.fastingHours}h';
    }

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Top Utility Row: Avatar + Date Capsule (left) · (+) and Calendar (right)
                Row(
                  children: [
                    TactileScale(
                      pressedScale: 0.92,
                      child: Tooltip(
                        message: 'Open profile',
                        child: Material(
                          color: AppColors.primarySoft,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: widget.onProfileTap,
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.borderHighlight,
                                  width: 1.2,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: FastyMascot(
                                mood: snapshot.mood,
                                size: 27,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TactileScale(
                          pressedScale: 0.96,
                          child: Material(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(999),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: _openMonthOverview,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: isFasting
                                              ? AppColors.primary
                                              : AppColors.accentWarm,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        dateLabel,
                                        maxLines: 1,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              color: AppColors.textPrimary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TactileScale(
                      child: SizedBox(
                        width: 38,
                        height: 38,
                        child: IconButton(
                          tooltip: 'Quick log',
                          padding: EdgeInsets.zero,
                          onPressed: () =>
                              _showQuickLogSheet(controller, insights),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(color: AppColors.border),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TactileScale(
                      child: SizedBox(
                        width: 38,
                        height: 38,
                        child: IconButton(
                          tooltip: 'Monthly overview',
                          padding: EdgeInsets.zero,
                          onPressed: _openMonthOverview,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(color: AppColors.border),
                          ),
                          icon: const Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // 2. Editorial Display Headline ("Measure") + Plan Pill ("[16:8 ⌄]")
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: StaggeredEntrance(
                        resetKey: isFasting,
                        offset: const Offset(0, 6),
                        duration: AppMotion.short,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            isFasting ? 'Fasting' : 'Not fasting',
                            style: theme.textTheme.displaySmall?.copyWith(
                              fontFamily: AppColors.fontDisplay,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.0,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    TactileScale(
                      pressedScale: 0.94,
                      child: Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: _openPlanSelection,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.border),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.shadow,
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  plan.name,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontFamily: AppColors.fontDisplay,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 3),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                  color: AppColors.textPrimary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // 3. Outlined "[Fastise+]" Badge + Short Focus Label + Micro Abbreviation + (i)
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: AppColors.textPrimary,
                          width: 1.2,
                        ),
                      ),
                      child: Text(
                        ramadanActive ? 'Ramadan' : 'Fastise+',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontFamily: AppColors.fontDisplay,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        shortStatus,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontFamily: AppColors.fontDisplay,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TactileScale(
                      child: Tooltip(
                        message: 'About Fasting Focus',
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _showFocusInfoSheet,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: AppColors.textPrimary,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'i',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontFamily: AppColors.fontDisplay,
                                color: AppColors.surfaceElevated,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // 4. Open-Canvas Bokeh Constellation Hero Dial
                const FastingHeroCard(),
                const RamadanCard(),
                const SizedBox(height: 22),

                // 5. "Following" 3-Column Soft-Tinted Bento Row (Activity / Body / Heart)
                Text(
                  'Following',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                WithingsFollowingRow(
                  streakDays: snapshot.streakDays,
                  weeklyAverage: weekStats.average,
                  waterCups: waterCups,
                  totalWaterCups: 8,
                  onStreakTap: widget.onProgressTap,
                  onAverageTap: widget.onProgressTap,
                  onWaterTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    controller.addWater(250);
                  },
                ),
                const SizedBox(height: 24),

                // 6. Detailed Withings Sparkline Cards ("MEASUREMENTS")
                const WithingsSectionLabel(title: 'MEASUREMENTS'),
                const SizedBox(height: 10),
                StaggeredEntrance(
                  index: 2,
                  child: WithingsWeeklyCard(
                    now: now,
                    weekStart: weekStart,
                    sessions: controller.sessions,
                    activeSession: controller.activeSession,
                    average: weekStats.average,
                    weekFasts: weekStats.count,
                    totalHours: weekStats.total.inMinutes / 60,
                    targetHours: plan.fastingHours,
                    onDetails: widget.onProgressTap,
                  ),
                ),
                const SizedBox(height: 12),
                StaggeredEntrance(
                  index: 3,
                  child: WaterTrackerCard(
                    waterMl: controller.todayWaterMl,
                    goalMl: FastingController.dailyWaterGoalMl,
                    onAdd: controller.addWater,
                  ),
                ),
                if (showWeight) ...[
                  const SizedBox(height: 12),
                  StaggeredEntrance(
                    index: 4,
                    child: WithingsWeightCard(
                      entries: insights.entries,
                      targetKg: insights.targetKg,
                      onTap: _openWeight,
                    ),
                  ),
                ],
                const SizedBox(height: 24),

                // 7. Chronological Measurement Timeline ("Recent")
                StaggeredEntrance(
                  index: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      WithingsSectionLabel(
                        title: 'Recent',
                        uppercase: false,
                        trailingLabel:
                            recent.isNotEmpty && widget.onHistoryTap != null
                            ? 'See all'
                            : null,
                        onTrailingTap: widget.onHistoryTap,
                      ),
                      const SizedBox(height: 10),
                      if (recent.isEmpty)
                        EmptyState(
                          icon: Icons.history_rounded,
                          title: 'No sessions yet',
                          message: isFasting
                              ? 'When you end this fast, it is listed here with its '
                                    'start and end time.'
                              : 'Start a fast when it begins and end it when you '
                                    'eat. Each finished fast is listed here.',
                          actionLabel: isFasting
                              ? null
                              : 'Start your first fast',
                          onAction: isFasting ? null : controller.startFasting,
                        )
                      else
                        WithingsRecentTimelineCard(sessions: recent),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
