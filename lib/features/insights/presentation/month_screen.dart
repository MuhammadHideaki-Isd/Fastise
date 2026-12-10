import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/ambient_canvas.dart';
import '../../../shared/widgets/editorial_surfaces.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../fasting/application/fasting_scope.dart';
import '../application/insights_service.dart';
import '../domain/insights.dart';

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Month by month: totals, a calendar of fasted days, and days the user
/// planned to fast, unified in the Withings+ Editorial Bone & Forest style.
class MonthScreen extends StatefulWidget {
  const MonthScreen({super.key});

  @override
  State<MonthScreen> createState() => _MonthScreenState();
}

class _MonthScreenState extends State<MonthScreen> {
  DateTime? _month;
  bool _planning = false;
  int _shiftDirection = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = FastingScope.of(context);
    final insights = InsightsScope.maybeOf(context);
    final now = controller.now();
    final month = _month ?? DateTime(now.year, now.month);
    final monthKey = '${month.year}-${month.month}';
    final summary = monthSummary(controller.sessions, month.year, month.month);
    final planned = insights?.plannedDays ?? const <String>{};
    final plan = planResult(
      plannedKeys: planned,
      summary: summary,
      year: month.year,
      month: month.month,
    );

    void shift(int delta) => setState(() {
      _shiftDirection = delta.sign;
      _month = DateTime(month.year, month.month + delta);
    });

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Month'),
      ),
      body: AmbientBackdrop(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  EditorialCard(
                    radius: 20,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Previous month',
                          onPressed: () => shift(-1),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Expanded(
                          child: StaggeredEntrance(
                            resetKey: monthKey,
                            offset: Offset(_shiftDirection * 12.0, 0),
                            duration: AppMotion.short,
                            child: Text(
                              '${_monthNames[month.month - 1]} ${month.year}',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontFamily: AppColors.fontDisplay,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next month',
                          onPressed: () => shift(1),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    resetKey: monthKey,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final textScale = MediaQuery.textScalerOf(
                          context,
                        ).scale(1.0);
                        final threeCol =
                            constraints.maxWidth >= 300 && textScale <= 1.3;
                        final fastsCard = StatCard(
                          compact: threeCol,
                          tone: StatCardTone.forest,
                          icon: Icons.check_circle_outline_rounded,
                          label: 'Fasts',
                          value: '${summary.count}',
                        );
                        final totalCard = StatCard(
                          compact: threeCol,
                          tone: StatCardTone.ochre,
                          icon: Icons.schedule_rounded,
                          label: 'Total',
                          value:
                              '${(summary.total.inMinutes / 60).toStringAsFixed(1)} h',
                        );
                        final avgCard = StatCard(
                          compact: threeCol,
                          tone: StatCardTone.water,
                          icon: Icons.timelapse_rounded,
                          label: 'Average',
                          value: summary.average == null
                              ? '—'
                              : formatDuration(summary.average!),
                        );
                        if (threeCol) {
                          return IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: fastsCard),
                                const SizedBox(width: 10),
                                Expanded(child: totalCard),
                                const SizedBox(width: 10),
                                Expanded(child: avgCard),
                              ],
                            ),
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: fastsCard),
                                  const SizedBox(width: 10),
                                  Expanded(child: totalCard),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            avgCard,
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  EditorialCard(
                    radius: 24,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const EditorialIconBadge(
                              icon: Icons.calendar_month_rounded,
                              size: 30,
                              iconSize: 16,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _planning
                                    ? 'Tap days you plan to fast'
                                    : 'Calendar',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontFamily: AppColors.fontDisplay,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (insights != null)
                              TactileScale(
                                child: Material(
                                  color: _planning
                                      ? AppColors.primary
                                      : AppColors.primarySoft,
                                  borderRadius: BorderRadius.circular(999),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () =>
                                        setState(() => _planning = !_planning),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 13,
                                        vertical: 6.5,
                                      ),
                                      child: Text(
                                        _planning ? 'Done' : 'Plan days',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              fontFamily: AppColors.fontDisplay,
                                              color: _planning
                                                  ? AppColors.onPrimary
                                                  : AppColors.primaryBright,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        StaggeredEntrance(
                          resetKey: monthKey,
                          offset: Offset(_shiftDirection * 14.0, 0),
                          duration: AppMotion.short,
                          child: _Calendar(
                            month: month,
                            today: now,
                            fasted: summary.fastedDays,
                            planned: planned,
                            onTap: _planning && insights != null
                                ? insights.togglePlanned
                                : null,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Wrap(
                          spacing: 16,
                          runSpacing: 6,
                          children: [
                            _Legend(filled: true, label: 'Fasted'),
                            _Legend(filled: false, label: 'Planned'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  EditorialCard(
                    radius: 18,
                    showShadow: false,
                    backgroundColor: plan.planned > 0
                        ? AppColors.primarySoft
                        : AppColors.surface,
                    borderColor: plan.planned > 0
                        ? AppColors.primary.withValues(alpha: 0.24)
                        : AppColors.border,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        EditorialIconBadge(
                          icon: plan.planned > 0
                              ? Icons.event_available_rounded
                              : Icons.touch_app_outlined,
                          size: 32,
                          iconSize: 16,
                          backgroundColor: plan.planned > 0
                              ? AppColors.surfaceElevated
                              : AppColors.primarySoft,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            plan.planned == 0
                                ? 'No days planned this month. Use Plan days to mark '
                                      'the days you want to fast.'
                                : 'Planned ${plan.planned} '
                                      '${plan.planned == 1 ? 'day' : 'days'} · '
                                      'fasted on ${plan.fasted} of them.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: plan.planned > 0
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary,
                              fontWeight: plan.planned > 0
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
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

class _Calendar extends StatelessWidget {
  const _Calendar({
    required this.month,
    required this.today,
    required this.fasted,
    required this.planned,
    required this.onTap,
  });

  final DateTime month;
  final DateTime today;
  final Set<int> fasted;
  final Set<String> planned;
  final ValueChanged<DateTime>? onTap;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final first = DateTime(month.year, month.month);
    final lead = first.weekday - 1; // Monday first
    final days = daysInMonth(month.year, month.month);
    final cells = <Widget>[
      for (final l in _letters)
        Center(
          child: Text(
            l,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
      for (var d = 1; d <= days; d++) _cell(context, theme, d),
    ];
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      children: cells,
    );
  }

  Widget _cell(BuildContext context, ThemeData theme, int d) {
    final date = DateTime(month.year, month.month, d);
    final isFasted = fasted.contains(d);
    final isPlanned = planned.contains(dateKey(date));
    final isToday =
        date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
    final label =
        '${date.day} ${_monthNames[date.month - 1]}'
        '${isFasted ? ', fasted' : ''}${isPlanned ? ', planned' : ''}';
    final cellDuration = AppMotion.resolve(
      context,
      const Duration(milliseconds: 180),
    );
    return Semantics(
      label: label,
      button: onTap != null,
      excludeSemantics: true,
      child: TactileScale(
        enabled: onTap != null,
        pressedScale: 0.90,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap == null ? null : () => onTap!(date),
          child: AnimatedContainer(
            duration: cellDuration,
            curve: AppMotion.standard,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isFasted
                  ? AppColors.primary
                  : (isToday ? AppColors.primarySoft : Colors.transparent),
              border: isPlanned
                  ? Border.all(
                      color: isFasted
                          ? AppColors.primaryDark
                          : AppColors.primary,
                      width: 2,
                    )
                  : (isToday && !isFasted
                        ? Border.all(color: AppColors.borderHighlight)
                        : null),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Text(
                  '$d',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: (isToday || isFasted)
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: isFasted
                        ? AppColors.onPrimary
                        : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.filled, required this.label});

  final bool filled;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? AppColors.primary : null,
            border: filled
                ? null
                : Border.all(color: AppColors.primary, width: 2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
