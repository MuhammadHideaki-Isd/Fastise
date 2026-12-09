import '../../insights/presentation/month_screen.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../fasting/application/fasting_scope.dart';
import '../../fasting/domain/fasting_stats.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final controller = FastingScope.of(context);
    final theme = Theme.of(context);
    final now = controller.now();
    final since = startOfLastDays(now, _days);
    final inRange = sessionsSince(controller.sessions, since);
    final stats = statsFor(inRange);
    final totals = dailyTotals(inRange, now, _days);

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              Text(
                'Progress',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontFamily: AppColors.fontDisplay,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Totals from your completed fasts.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 7, label: Text('7 days')),
                  ButtonSegment(value: 30, label: Text('30 days')),
                ],
                selected: {_days},
                onSelectionChanged: (s) => setState(() => _days = s.first),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '${formatDate(since)} – ${formatDate(now)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (stats.count == 0)
                const EmptyState(
                  icon: Icons.insights_outlined,
                  title: 'Not enough data yet',
                  message: 'Finish a fast and your totals will show up here.',
                )
              else ...[
                StaggeredEntrance(
                  resetKey: _days,
                  offset: const Offset(0, 6),
                  duration: AppMotion.medium,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final textScale = MediaQuery.textScalerOf(
                        context,
                      ).scale(1.0);
                      final threeCol =
                          constraints.maxWidth >= 300 && textScale <= 1.3;
                      final sessionsCard = StatCard(
                        compact: threeCol,
                        icon: Icons.check_circle_outline_rounded,
                        value: '${stats.count}',
                        label: 'Sessions',
                        sublabel: 'completed',
                      );
                      final totalCard = StatCard(
                        compact: threeCol,
                        icon: Icons.schedule_rounded,
                        value: _hours(stats.total),
                        label: 'Total fasting',
                        sublabel: 'in $_days d',
                      );
                      final avgCard = StatCard(
                        compact: threeCol,
                        icon: Icons.timelapse_rounded,
                        value: formatDuration(stats.average!),
                        label: 'Average session',
                        sublabel: 'per fast',
                      );
                      if (threeCol) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: sessionsCard),
                            const SizedBox(width: 10),
                            Expanded(child: totalCard),
                            const SizedBox(width: 10),
                            Expanded(child: avgCard),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: sessionsCard),
                              const SizedBox(width: 12),
                              Expanded(child: totalCard),
                            ],
                          ),
                          const SizedBox(height: 12),
                          avgCard,
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 26),
                Text(
                  'FASTING TIME PER DAY',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                _BarChart(totals: totals, today: now, showLabels: _days <= 7),
              ],
              const SizedBox(height: 16),
              Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  title: Text(
                    'Month by month',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFamily: AppColors.fontDisplay,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Calendar, totals and the days you plan to fast',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MonthScreen(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _hours(Duration d) =>
      '${(d.inMinutes / 60).toStringAsFixed(1)} h';
}

class _BarChart extends StatefulWidget {
  const _BarChart({
    required this.totals,
    required this.today,
    required this.showLabels,
  });

  final List<({DateTime day, Duration total})> totals;
  final DateTime today;
  final bool showLabels;

  @override
  State<_BarChart> createState() => _BarChartState();
}

class _BarChartState extends State<_BarChart>
    with SingleTickerProviderStateMixin {
  static const _height = 152.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduceMotion(context)) {
      _controller.value = 1.0;
      _started = true;
    } else if (!_started) {
      _started = true;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant _BarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameTotals(oldWidget.totals, widget.totals)) {
      if (AppMotion.reduceMotion(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  static bool _sameTotals(
    List<({DateTime day, Duration total})> a,
    List<({DateTime day, Duration total})> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].day != b[i].day || a[i].total != b[i].total) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totals = widget.totals;
    final today = widget.today;
    final showLabels = widget.showLabels;
    final textTheme = Theme.of(context).textTheme;
    final max = totals.fold<int>(
      0,
      (m, t) => t.total.inSeconds > m ? t.total.inSeconds : m,
    );
    final activeDays = totals.where((t) => t.total > Duration.zero).length;
    final summary = [
      for (final t in totals)
        if (t.total > Duration.zero)
          '${formatDate(t.day)}: ${formatDuration(t.total)}',
    ].join(', ');
    final count = totals.length;

    return Semantics(
      label: 'Fasting time per day. $summary',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$activeDays of ${totals.length} days logged',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (max > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Text(
                        'Peak ${(max / 3600).toStringAsFixed(0)}h',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: _height,
                child: Stack(
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          height: 1,
                          color: AppColors.border.withValues(alpha: 0.5),
                        ),
                        Container(
                          height: 1,
                          color: AppColors.border.withValues(alpha: 0.5),
                        ),
                        Container(height: 1, color: AppColors.borderHighlight),
                      ],
                    ),
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final raw = _controller.value;
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (var i = 0; i < count; i++)
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: showLabels ? 5 : 1.3,
                                  ),
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: _buildBar(
                                      totals[i],
                                      max: max,
                                      today: today,
                                      index: i,
                                      count: count,
                                      rawProgress: raw,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              if (showLabels) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final t in totals)
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Text(
                              formatDate(t.day).substring(0, 3),
                              textAlign: TextAlign.center,
                              style: textTheme.labelSmall?.copyWith(
                                color: isSameDay(t.day, today)
                                    ? AppColors.primaryBright
                                    : AppColors.textSecondary,
                                fontWeight: isSameDay(t.day, today)
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBar(
    ({DateTime day, Duration total}) item, {
    required int max,
    required DateTime today,
    required int index,
    required int count,
    required double rawProgress,
  }) {
    final isToday = isSameDay(item.day, today);
    final isEmpty = item.total == Duration.zero;
    final targetHeight = isEmpty || max == 0
        ? 4.0
        : (_height * item.total.inSeconds / max).clamp(8.0, _height);
    final start = count <= 1 ? 0.0 : (index / (count - 1)) * 0.42;
    final local = rawProgress <= start
        ? 0.0
        : AppMotion.standard.transform(
            ((rawProgress - start) / (1.0 - start)).clamp(0.0, 1.0),
          );
    final barHeight = isEmpty ? 4.0 : 4.0 + (targetHeight - 4.0) * local;

    return Container(
      height: barHeight,
      decoration: BoxDecoration(
        color: isEmpty
            ? AppColors.track
            : isToday
            ? AppColors.primaryDark
            : AppColors.primary,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(8),
          bottom: Radius.circular(3),
        ),
      ),
    );
  }
}
