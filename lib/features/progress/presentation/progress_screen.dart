import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_page_route.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/editorial_surfaces.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../fasting/application/fasting_scope.dart';
import '../../fasting/domain/fasting_stats.dart';
import '../../insights/presentation/month_screen.dart';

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
    final targetHours = controller.selectedPlan.fastingHours;

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
            children: [
              EditorialScreenHeader(
                title: 'Progress',
                subtitle: 'Totals and daily rhythm from your completed fasts.',
                trailing: EditorialCapsulePill(
                  icon: Icons.calendar_today_rounded,
                  label: '${formatDate(since)} – ${formatDate(now)}',
                  onTap: () => Navigator.of(context).push(
                    AppPageRoute<void>(builder: (_) => const MonthScreen()),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 7, label: Text('7 days')),
                  ButtonSegment(value: 30, label: Text('30 days')),
                ],
                selected: {_days},
                onSelectionChanged: (s) => setState(() => _days = s.first),
              ),
              const SizedBox(height: 18),
              if (stats.count == 0)
                const StaggeredEntrance(
                  child: EmptyState(
                    icon: Icons.insights_outlined,
                    title: 'Not enough data yet',
                    message:
                        'Finish a fast and your totals will show up here.',
                  ),
                )
              else ...[
                StaggeredEntrance(
                  resetKey: _days,
                  offset: const Offset(0, 8),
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
                        tone: StatCardTone.forest,
                        icon: Icons.check_circle_outline_rounded,
                        value: '${stats.count}',
                        label: 'Sessions',
                        sublabel: 'completed',
                      );
                      final totalCard = StatCard(
                        compact: threeCol,
                        tone: StatCardTone.ochre,
                        icon: Icons.schedule_rounded,
                        value: _hours(stats.total),
                        label: 'Total fasting',
                        sublabel: 'in $_days d',
                      );
                      final avgCard = StatCard(
                        compact: threeCol,
                        tone: StatCardTone.water,
                        icon: Icons.timelapse_rounded,
                        value: formatDuration(stats.average!),
                        label: 'Average session',
                        sublabel: 'per fast',
                      );
                      if (threeCol) {
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: sessionsCard),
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
                                Expanded(child: sessionsCard),
                                const SizedBox(width: 12),
                                Expanded(child: totalCard),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          avgCard,
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'FASTING TIME PER DAY',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 10),
                StaggeredEntrance(
                  index: 1,
                  resetKey: _days,
                  child: _BarChart(
                    totals: totals,
                    today: now,
                    targetHours: targetHours,
                    showLabels: _days <= 7,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              StaggeredEntrance(
                index: 2,
                child: EditorialNavTile(
                  icon: Icons.calendar_month_rounded,
                  title: 'Month by month',
                  subtitle: 'Calendar, totals and the days you plan to fast',
                  onTap: () => Navigator.of(context).push(
                    AppPageRoute<void>(builder: (_) => const MonthScreen()),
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
    required this.targetHours,
    required this.showLabels,
  });

  final List<({DateTime day, Duration total})> totals;
  final DateTime today;
  final int targetHours;
  final bool showLabels;

  @override
  State<_BarChart> createState() => _BarChartState();
}

class _BarChartState extends State<_BarChart>
    with SingleTickerProviderStateMixin {
  static const _height = 158.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  bool _started = false;
  int? _selectedIndex;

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
      _selectedIndex = null;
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

  void _toggleBar(int index) {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _selectedIndex = _selectedIndex == index ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final totals = widget.totals;
    final today = widget.today;
    final showLabels = widget.showLabels;
    final textTheme = Theme.of(context).textTheme;
    final maxLogged = totals.fold<int>(
      0,
      (m, t) => t.total.inSeconds > m ? t.total.inSeconds : m,
    );
    final targetSeconds = widget.targetHours * 3600;
    final chartMax = math.max(maxLogged, targetSeconds);
    final activeDays = totals.where((t) => t.total > Duration.zero).length;
    final summary = [
      for (final t in totals)
        if (t.total > Duration.zero)
          '${formatDate(t.day)}: ${formatDuration(t.total)}',
    ].join(', ');
    final count = totals.length;
    final selected =
        (_selectedIndex != null && _selectedIndex! < totals.length)
        ? totals[_selectedIndex!]
        : null;

    final targetRatio = chartMax <= 0
        ? 0.0
        : (targetSeconds / chartMax).clamp(0.0, 1.0);
    final targetTop = (_height * (1.0 - targetRatio)).clamp(4.0, _height - 6.0);

    return Semantics(
      label: 'Fasting time per day. $summary',
      excludeSemantics: true,
      child: EditorialCard(
        radius: 24,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const EditorialIconBadge(
                  icon: Icons.bar_chart_rounded,
                  size: 28,
                  iconSize: 15,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    selected != null
                        ? formatDate(selected.day, full: true)
                        : '$activeDays of ${totals.length} days logged',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: selected != null
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (selected != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentWarmSoft,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.accentWarm.withValues(alpha: 0.40),
                      ),
                    ),
                    child: Text(
                      selected.total == Duration.zero
                          ? '0 h logged'
                          : '${(selected.total.inMinutes / 60).toStringAsFixed(1)} h fasted',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.accentWarmDeep,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  )
                else if (maxLogged > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      'Peak ${(maxLogged / 3600).toStringAsFixed(0)}h',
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
                clipBehavior: Clip.none,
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
                  // Dashed plan target reference line
                  if (chartMax > 0)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: targetTop,
                      child: IgnorePointer(
                        child: CustomPaint(
                          size: const Size(double.infinity, 1),
                          painter: _DashedTargetLinePainter(
                            color: AppColors.accentWarm.withValues(alpha: 0.52),
                          ),
                        ),
                      ),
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
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _toggleBar(i),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: showLabels ? 4.5 : 1.2,
                                  ),
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: _buildBar(
                                      totals[i],
                                      max: chartMax,
                                      targetSeconds: targetSeconds,
                                      today: today,
                                      index: i,
                                      count: count,
                                      isSelected: _selectedIndex == i,
                                      hasSelection: _selectedIndex != null,
                                      rawProgress: raw,
                                    ),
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
                  for (var i = 0; i < totals.length; i++)
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Text(
                            formatDate(totals[i].day).substring(0, 3),
                            textAlign: TextAlign.center,
                            style: textTheme.labelSmall?.copyWith(
                              color: _selectedIndex == i
                                  ? AppColors.accentWarmDeep
                                  : isSameDay(totals[i].day, today)
                                  ? AppColors.primaryBright
                                  : AppColors.textSecondary,
                              fontWeight:
                                  (_selectedIndex == i ||
                                      isSameDay(totals[i].day, today))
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
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 10,
                  height: 2,
                  color: AppColors.accentWarm.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${widget.targetHours}h target · tap any bar to inspect',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBar(
    ({DateTime day, Duration total}) item, {
    required int max,
    required int targetSeconds,
    required DateTime today,
    required int index,
    required int count,
    required bool isSelected,
    required bool hasSelection,
    required double rawProgress,
  }) {
    final isToday = isSameDay(item.day, today);
    final isEmpty = item.total == Duration.zero;
    final metTarget = !isEmpty && item.total.inSeconds >= targetSeconds;
    final targetHeight = isEmpty || max == 0
        ? 5.0
        : (_height * item.total.inSeconds / max).clamp(9.0, _height);
    final start = count <= 1 ? 0.0 : (index / (count - 1)) * 0.42;
    final local = rawProgress <= start
        ? 0.0
        : AppMotion.standard.transform(
            ((rawProgress - start) / (1.0 - start)).clamp(0.0, 1.0),
          );
    final barHeight = isEmpty ? 5.0 : 5.0 + (targetHeight - 5.0) * local;
    final dimmed = hasSelection && !isSelected;

    return AnimatedOpacity(
      duration: AppMotion.resolve(context, AppMotion.micro),
      opacity: dimmed ? 0.48 : 1.0,
      child: Container(
        height: barHeight,
        decoration: BoxDecoration(
          gradient: isEmpty
              ? null
              : LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isSelected
                      ? const [AppColors.accentWarm, AppColors.accentWarmDeep]
                      : metTarget || isToday
                      ? const [AppColors.primary, AppColors.primaryDark]
                      : [
                          AppColors.primary.withValues(alpha: 0.80),
                          AppColors.primary,
                        ],
                ),
          color: isEmpty
              ? (isSelected ? AppColors.accentWarm : AppColors.track)
              : null,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(9),
            bottom: Radius.circular(4),
          ),
        ),
      ),
    );
  }
}

class _DashedTargetLinePainter extends CustomPainter {
  const _DashedTargetLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (var x = 0.0; x < size.width; x += 8.0) {
      canvas.drawLine(Offset(x, 0), Offset(math.min(x + 4.5, size.width), 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedTargetLinePainter old) => old.color != color;
}
