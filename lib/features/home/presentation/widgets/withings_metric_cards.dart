import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/motion_primitives.dart';
import '../../../fasting/domain/fasting_plan.dart';
import '../../../fasting/domain/fasting_session.dart';
import '../../../fasting/presentation/session_details.dart';
import '../../../insights/domain/insights.dart';

/// Withings+ inspired 3-column pastel Bento row ("Following" -> Activity / Body / Heart)
/// built 100% from existing Bone & Forest tokens (`accentWarmSoft`, `primarySoft`,
/// and `errorSoft`) with spring entrance and interactive icon pop on tap.
class WithingsFollowingRow extends StatelessWidget {
  const WithingsFollowingRow({
    super.key,
    required this.streakDays,
    required this.weeklyAverage,
    required this.waterCups,
    required this.totalWaterCups,
    this.onStreakTap,
    this.onAverageTap,
    this.onWaterTap,
  });

  final int streakDays;
  final Duration? weeklyAverage;
  final int waterCups;
  final int totalWaterCups;
  final VoidCallback? onStreakTap;
  final VoidCallback? onAverageTap;
  final VoidCallback? onWaterTap;

  @override
  Widget build(BuildContext context) {
    final streakSubtitle = streakDays <= 0
        ? 'Start today'
        : '+$streakDays ${streakDays == 1 ? 'day' : 'days'}';
    final avgSubtitle = weeklyAverage == null
        ? 'Stable'
        : formatDuration(weeklyAverage!);
    final waterSubtitle = '$waterCups of $totalWaterCups';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: StaggeredEntrance(
              index: 1,
              offset: const Offset(0, 10),
              child: _FollowingBentoTile(
                backgroundColor: AppColors.accentWarmSoft,
                borderColor: AppColors.accentWarm.withValues(alpha: 0.22),
                icon: Icons.directions_run_rounded,
                iconColor: AppColors.accentWarm,
                title: 'Streak',
                titleColor: AppColors.textPrimary,
                subtitle: streakSubtitle,
                subtitleColor: AppColors.accentWarmDeep,
                popKey: streakDays,
                onTap: onStreakTap,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StaggeredEntrance(
              index: 2,
              offset: const Offset(0, 10),
              child: _FollowingBentoTile(
                backgroundColor: AppColors.primarySoft,
                borderColor: AppColors.primary.withValues(alpha: 0.20),
                icon: Icons.accessibility_new_rounded,
                iconColor: AppColors.primary,
                title: 'Average',
                titleColor: AppColors.primaryDark,
                subtitle: avgSubtitle,
                subtitleColor: AppColors.textPrimary,
                popKey: avgSubtitle,
                onTap: onAverageTap,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StaggeredEntrance(
              index: 3,
              offset: const Offset(0, 10),
              child: _FollowingBentoTile(
                backgroundColor: AppColors.errorSoft,
                borderColor: AppColors.error.withValues(alpha: 0.16),
                icon: Icons.favorite_rounded,
                iconColor: AppColors.error,
                title: 'Water',
                titleColor: AppColors.textPrimary,
                subtitle: waterSubtitle,
                subtitleColor: AppColors.textPrimary,
                popKey: waterCups,
                onTap: onWaterTap,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FollowingBentoTile extends StatelessWidget {
  const _FollowingBentoTile({
    required this.backgroundColor,
    required this.borderColor,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.titleColor,
    required this.subtitle,
    required this.subtitleColor,
    required this.popKey,
    this.onTap,
  });

  final Color backgroundColor;
  final Color borderColor;
  final IconData icon;
  final Color iconColor;
  final String title;
  final Color titleColor;
  final String subtitle;
  final Color subtitleColor;
  final Object popKey;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final popDuration = AppMotion.resolve(context, AppMotion.short);

    return TactileScale(
      pressedScale: 0.94,
      enabled: onTap != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 10, 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TweenAnimationBuilder<double>(
                    key: ValueKey(popKey),
                    tween: Tween<double>(
                      begin: popDuration == Duration.zero ? 1.0 : 0.84,
                      end: 1.0,
                    ),
                    duration: popDuration,
                    curve: AppMotion.gentleSpring,
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceElevated,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 18, color: iconColor),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      maxLines: 1,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontFamily: AppColors.fontDisplay,
                        color: titleColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      subtitle,
                      maxLines: 1,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: subtitleColor,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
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

/// iOS grouped section eyebrow header ("MY FOCUS", "MEASUREMENTS") with an
/// optional trailing action button.
class WithingsSectionLabel extends StatelessWidget {
  const WithingsSectionLabel({
    super.key,
    required this.title,
    this.uppercase = true,
    this.trailingLabel,
    this.onTrailingTap,
  });

  final String title;
  final bool uppercase;
  final String? trailingLabel;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: uppercase
              ? Text(
                  title,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                )
              : Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontFamily: AppColors.fontDisplay,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
        if (trailingLabel != null && onTrailingTap != null)
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
            onPressed: onTrailingTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  trailingLabel!,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Shared Withings Health Mate iOS horizontal metric card shell:
/// uniform `AppColors.surface` card, eyebrow icon + title + timestamp/action,
/// bold primary data point on the bottom-left, and an inline mini-chart on the
/// bottom-right.
class WithingsMetricCardShell extends StatelessWidget {
  const WithingsMetricCardShell({
    super.key,
    required this.icon,
    required this.title,
    required this.primaryValue,
    required this.subtitle,
    required this.miniGraphic,
    this.trailingContext,
    this.onTap,
    this.footer,
    this.accent = AppColors.primary,
    this.accentSoft = AppColors.primarySoft,
  });

  final IconData icon;
  final String title;
  final String primaryValue;
  final String subtitle;
  final Widget miniGraphic;
  final String? trailingContext;
  final VoidCallback? onTap;
  final Widget? footer;
  final Color accent;
  final Color accentSoft;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TactileScale(
      enabled: onTap != null,
      pressedScale: 0.985,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 10,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: accentSoft,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: accent.withValues(alpha: 0.30),
                          ),
                        ),
                        child: Icon(icon, size: 14, color: accent),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontFamily: AppColors.fontDisplay,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (trailingContext != null) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          flex: 0,
                          child: Text(
                            trailingContext!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      if (onTap != null) ...[
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 19,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                primaryValue,
                                maxLines: 1,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontFamily: AppColors.fontDisplay,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                  letterSpacing: -0.6,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      miniGraphic,
                    ],
                  ),
                  if (footer != null) ...[
                    const Padding(
                      padding: EdgeInsets.only(top: 13, bottom: 11),
                      child: Divider(height: 1),
                    ),
                    footer!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Withings-style weekly fasting metric card combining:
/// - Weekly average duration (primary data point)
/// - Weekly session count & total hours
/// - Inline 7-day mini bar-sparkline on the right
/// - Mon–Sun status strip along the bottom
class WithingsWeeklyCard extends StatelessWidget {
  const WithingsWeeklyCard({
    super.key,
    required this.now,
    required this.weekStart,
    required this.sessions,
    required this.activeSession,
    required this.average,
    required this.weekFasts,
    required this.totalHours,
    required this.targetHours,
    this.onDetails,
  });

  final DateTime now;
  final DateTime weekStart;
  final List<FastingSession> sessions;
  final FastingSession? activeSession;
  final Duration? average;
  final int weekFasts;
  final double totalHours;
  final int targetHours;
  final VoidCallback? onDetails;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final running = activeSession != null;
    final chartDuration = AppMotion.resolve(context, AppMotion.long);

    // Compute Mon..Sun daily hours for the inline mini bar-sparkline
    final dayHours = List<double>.generate(7, (i) {
      final day = DateTime(weekStart.year, weekStart.month, weekStart.day + i);
      var sec = 0;
      for (final s in sessions) {
        if (isSameDay(s.startAt, day)) {
          sec += s.actualDurationSeconds ?? s.actualDuration.inSeconds;
        }
      }
      if (isSameDay(day, now) && activeSession != null) {
        sec += activeSession!.elapsed(now).inSeconds;
      }
      return sec / 3600.0;
    });
    final todayIndex = now.difference(weekStart).inDays.clamp(0, 6);

    return WithingsMetricCardShell(
      icon: Icons.insights_rounded,
      title: 'This week',
      trailingContext: onDetails != null ? 'Details' : null,
      onTap: onDetails,
      primaryValue: '${totalHours.toStringAsFixed(1)} h',
      subtitle:
          '${weekFasts == 1 ? '1 fast' : '$weekFasts fasts'} · '
          '${totalHours.toStringAsFixed(1)} h total',
      miniGraphic: SizedBox(
        width: 86,
        height: 40,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(
            begin: chartDuration == Duration.zero ? 1.0 : 0.0,
            end: 1.0,
          ),
          duration: chartDuration,
          curve: AppMotion.standard,
          builder: (context, anim, _) => CustomPaint(
            painter: _MiniWeekBarsPainter(
              hours: dayHours,
              targetHours: targetHours.toDouble(),
              todayIndex: todayIndex,
              animation: anim,
            ),
          ),
        ),
      ),
      footer: Row(
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(child: _buildDayCell(context, theme, i, running)),
        ],
      ),
    );
  }

  Widget _buildDayCell(
    BuildContext context,
    ThemeData theme,
    int i,
    bool running,
  ) {
    final day = DateTime(weekStart.year, weekStart.month, weekStart.day + i);
    final isToday = isSameDay(day, now);
    final done = sessions.any((s) => isSameDay(s.startAt, day));
    final runningToday = isToday && running;
    final shortDuration = AppMotion.resolve(context, AppMotion.short);

    final BoxDecoration markDecoration;
    Widget? markChild;
    if (done && !runningToday) {
      markDecoration = const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      );
      markChild = TweenAnimationBuilder<double>(
        key: ValueKey('done-$i'),
        tween: Tween<double>(
          begin: shortDuration == Duration.zero ? 1.0 : 0.5,
          end: 1.0,
        ),
        duration: shortDuration,
        curve: AppMotion.gentleSpring,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: const Icon(
          Icons.check_rounded,
          size: 14,
          color: AppColors.onPrimary,
        ),
      );
    } else if (runningToday) {
      markDecoration = BoxDecoration(
        color: AppColors.primarySoft,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary, width: 2),
      );
    } else {
      markDecoration = BoxDecoration(
        color: AppColors.surfaceSubtle,
        shape: BoxShape.circle,
        border: isToday ? Border.all(color: AppColors.borderHighlight) : null,
      );
    }

    return Semantics(
      label: done
          ? 'Fasted'
          : runningToday
          ? 'Fasting now'
          : 'No fast',
      child: AnimatedContainer(
        duration: shortDuration,
        curve: AppMotion.standard,
        margin: const EdgeInsets.symmetric(horizontal: 1.5),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: isToday ? AppColors.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            AnimatedContainer(
              duration: shortDuration,
              curve: AppMotion.standard,
              width: 22,
              height: 22,
              decoration: markDecoration,
              child: markChild,
            ),
            const SizedBox(height: 5),
            Text(
              _letters[i],
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                color: isToday
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniWeekBarsPainter extends CustomPainter {
  const _MiniWeekBarsPainter({
    required this.hours,
    required this.targetHours,
    required this.todayIndex,
    required this.animation,
  });

  final List<double> hours;
  final double targetHours;
  final int todayIndex;
  final double animation;

  @override
  void paint(Canvas canvas, Size size) {
    if (hours.isEmpty) return;
    final maxVal = math.max(
      targetHours,
      hours.fold<double>(0.0, (m, v) => v > m ? v : m),
    );
    final count = hours.length;
    const gap = 4.5;
    final barWidth = math.max(4.0, (size.width - gap * (count - 1)) / count);

    // Subtle horizontal target guide dashed/hairline
    if (maxVal > 0) {
      final targetY =
          size.height - (targetHours / maxVal).clamp(0.0, 1.0) * size.height;
      canvas.drawLine(
        Offset(0, targetY),
        Offset(size.width, targetY),
        Paint()
          ..color = AppColors.borderHighlight.withValues(alpha: 0.65)
          ..strokeWidth = 1,
      );
    }

    for (var i = 0; i < count; i++) {
      final x = i * (barWidth + gap);
      final val = hours[i];
      final isEmpty = val <= 0.01;
      final isToday = i == todayIndex;
      final targetH = isEmpty || maxVal <= 0
          ? 4.5
          : (size.height * (val / maxVal)).clamp(7.0, size.height);
      final h = isEmpty ? 4.5 : 4.5 + (targetH - 4.5) * animation;
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, size.height - h, barWidth, h),
        const Radius.circular(999),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isEmpty
              ? AppColors.track
              : (isToday ? AppColors.primaryDark : AppColors.primary),
      );
    }
  }

  @override
  bool shouldRepaint(_MiniWeekBarsPainter old) =>
      old.hours != hours ||
      old.targetHours != targetHours ||
      old.todayIndex != todayIndex ||
      old.animation != animation;
}

/// Withings-style Fasting Schedule metric card with an inline 24-hour
/// fasting/eating split gauge on the right.
class WithingsPlanCard extends StatelessWidget {
  const WithingsPlanCard({
    super.key,
    required this.plan,
    required this.onTap,
  });

  final FastingPlan plan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WithingsMetricCardShell(
      icon: Icons.schedule_rounded,
      title: 'Fasting plan',
      trailingContext: 'Change',
      onTap: onTap,
      primaryValue: plan.name,
      subtitle: '${plan.fastingHours}h fast · ${plan.eatingHours}h eating',
      miniGraphic: SizedBox(
        width: 88,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedSplitBar(
              primaryFlex: plan.fastingHours,
              secondaryFlex: plan.eatingHours,
              height: 8,
              gap: 3,
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '0h',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '24h',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: AppColors.accentWarmDeep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Withings-style Weight trend card with a smooth curved bezier sparkline.
/// Rendered only when optional weight tracking is enabled in Profile.
class WithingsWeightCard extends StatelessWidget {
  const WithingsWeightCard({
    super.key,
    required this.entries,
    required this.targetKg,
    required this.onTap,
  });

  final List<WeightEntry> entries;
  final double? targetKg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final latest = entries.isEmpty ? null : entries.last;
    final String subtitle;
    if (latest == null) {
      subtitle = 'Tap to log your first entry';
    } else if (targetKg != null) {
      final diff = (latest.kg - targetKg!).abs().toStringAsFixed(1);
      subtitle = '$diff kg to target';
    } else {
      subtitle = '${entries.length} ${entries.length == 1 ? 'entry' : 'entries'} logged';
    }

    return WithingsMetricCardShell(
      icon: Icons.monitor_weight_outlined,
      title: 'Weight',
      trailingContext: latest == null ? 'Log' : formatDate(latest.date),
      onTap: onTap,
      primaryValue: latest == null ? '—' : '${latest.kg.toStringAsFixed(1)} kg',
      subtitle: subtitle,
      miniGraphic: SizedBox(
        width: 88,
        height: 38,
        child: CustomPaint(
          painter: _WeightSparklinePainter(
            values: entries.length > 8
                ? entries
                      .sublist(entries.length - 8)
                      .map((e) => e.kg)
                      .toList()
                : entries.map((e) => e.kg).toList(),
          ),
        ),
      ),
    );
  }
}

class _WeightSparklinePainter extends CustomPainter {
  const _WeightSparklinePainter({required this.values});

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) {
      final y = size.height * 0.62;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..color = AppColors.track
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
      if (values.length == 1) {
        canvas.drawCircle(
          Offset(size.width - 4, y),
          4,
          Paint()..color = AppColors.primary,
        );
      }
      return;
    }

    var minV = values.first;
    var maxV = values.first;
    for (final v in values) {
      if (v < minV) minV = v;
      if (v > maxV) maxV = v;
    }
    final span = math.max(0.4, maxV - minV);
    const padX = 4.0;
    const padY = 5.0;
    final drawW = size.width - padX * 2;
    final drawH = size.height - padY * 2;

    final points = <Offset>[
      for (var i = 0; i < values.length; i++)
        Offset(
          padX + drawW * (i / (values.length - 1)),
          padY + drawH * (1.0 - (values[i] - minV) / span),
        ),
    ];

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    // Soft area fill beneath the Withings sparkline curve
    final fillPath = Path.from(path)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primary.withValues(alpha: 0.22),
            AppColors.primary.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(points.last, 3.8, Paint()..color = AppColors.primary);
    canvas.drawCircle(points.last, 1.6, Paint()..color = AppColors.surface);
  }

  @override
  bool shouldRepaint(_WeightSparklinePainter old) => old.values != values;
}

/// Withings chronological "Latest Measurements" timeline card for recent
/// completed fasting sessions.
class WithingsRecentTimelineCard extends StatelessWidget {
  const WithingsRecentTimelineCard({super.key, required this.sessions});

  final List<FastingSession> sessions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = AppMotion.reduceMotion(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < sessions.length; i++) ...[
              if (i > 0) const Divider(indent: 52, endIndent: 16, height: 1),
              _buildRow(context, theme, sessions[i], reduceMotion),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    ThemeData theme,
    FastingSession session,
    bool reduceMotion,
  ) {
    final plannedSec = session.plannedDuration.inSeconds;
    final actualSec = session.actualDuration.inSeconds;
    final ratio = plannedSec <= 0
        ? 0.0
        : (actualSec / plannedSec).clamp(0.0, 1.0);
    final metTarget = plannedSec > 0 && actualSec >= plannedSec;

    return InkWell(
      onTap: () => showSessionDetailSheet(context, session),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 10, 13),
        child: Row(
          children: [
            // Timeline node badge
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: metTarget ? AppColors.primary : AppColors.primarySoft,
                shape: BoxShape.circle,
                border: metTarget
                    ? null
                    : Border.all(color: AppColors.primary, width: 1.6),
              ),
              child: Icon(
                metTarget ? Icons.check_rounded : Icons.timelapse_rounded,
                size: 13,
                color: metTarget ? AppColors.onPrimary : AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatDate(session.startAt),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatTime(session.startAt)} → '
                    '${formatTime(session.endAt ?? session.startAt)}'
                    '${session.edited ? ' · edited' : ''}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatDuration(session.actualDuration),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontFamily: AppColors.fontDisplay,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                SizedBox(
                  width: 48,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: reduceMotion ? ratio : 0.0,
                        end: ratio,
                      ),
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 380),
                      curve: AppMotion.standard,
                      builder: (context, val, _) => LinearProgressIndicator(
                        value: val,
                        minHeight: 4,
                        backgroundColor: AppColors.track,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
