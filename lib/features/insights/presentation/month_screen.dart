import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/motion_primitives.dart';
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
/// planned to fast. Layout mirrors the plan selection screen.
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

    Widget number(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: AppColors.fontDisplay,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Month')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Row(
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
                          style: theme.textTheme.headlineSmall?.copyWith(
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
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        number('Fasts', '${summary.count}'),
                        number(
                          'Total',
                          '${(summary.total.inMinutes / 60).toStringAsFixed(1)} h',
                        ),
                        number(
                          'Average',
                          summary.average == null
                              ? '—'
                              : formatDuration(summary.average!),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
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
                              TextButton(
                                onPressed: () =>
                                    setState(() => _planning = !_planning),
                                child: Text(_planning ? 'Done' : 'Plan days'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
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
                ),
                const SizedBox(height: 14),
                Text(
                  plan.planned == 0
                      ? 'No days planned this month. Use Plan days to mark '
                            'the days you want to fast.'
                      : 'Planned ${plan.planned} '
                            '${plan.planned == 1 ? 'day' : 'days'} · '
                            'fasted on ${plan.fasted} of them.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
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
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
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
              color: isFasted ? AppColors.primary : Colors.transparent,
              border: isPlanned
                  ? Border.all(
                      color: isFasted
                          ? AppColors.primaryDark
                          : AppColors.primary,
                      width: 2,
                    )
                  : null,
            ),
            child: Text(
              '$d',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                color: isFasted ? AppColors.onPrimary : AppColors.textPrimary,
                decoration: isToday ? TextDecoration.underline : null,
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
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
