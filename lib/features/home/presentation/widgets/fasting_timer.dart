import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Precision chronograph timer dial wrapped in an isolated [RepaintBoundary]
/// so 1-second ticks never trigger layout or repaints in surrounding cards.
class FastingTimer extends StatelessWidget {
  const FastingTimer({
    super.key,
    required this.statusLabel,
    required this.timeText,
    required this.progress,
    required this.caption,
    this.isActive = false,
    this.isTargetReached = false,
    this.maxSize = 182,
  });

  final String statusLabel;
  final String timeText;

  /// 0..1
  final double progress;
  final String caption;
  final bool isActive;
  final bool isTargetReached;
  final double maxSize;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final clamped = progress.clamp(0.0, 1.0);
    final badgeBg = isTargetReached
        ? AppColors.accentWarmSoft
        : AppColors.surfaceElevated;
    final badgeBorder = isTargetReached
        ? AppColors.accentWarm.withValues(alpha: 0.45)
        : (isActive
              ? AppColors.primary.withValues(alpha: 0.45)
              : AppColors.borderHighlight);
    final badgeFg = isTargetReached
        ? AppColors.accentWarm
        : (isActive ? AppColors.primaryBright : AppColors.textSecondary);
    final dotColor = isTargetReached
        ? AppColors.accentWarm
        : (isActive ? AppColors.primary : AppColors.textSecondary);

    return RepaintBoundary(
      child: Semantics(
        label:
            '$statusLabel, $timeText, ${(clamped * 100).round()}% of target',
        excludeSemantics: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final ringSize = math.min(maxSize, constraints.maxWidth);
            return SizedBox(
              width: ringSize,
              height: ringSize,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: clamped),
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                builder: (context, animatedProgress, child) {
                  return CustomPaint(
                    painter: _ChronographRingPainter(
                      progress: animatedProgress,
                      isActive: isActive,
                      isTargetReached: isTargetReached,
                    ),
                    child: child,
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9.5,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: badgeBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: dotColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  statusLabel,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: badgeFg,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          timeText,
                          style: textTheme.headlineMedium?.copyWith(
                            fontFamily: AppColors.fontDisplay,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.9,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          caption,
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: isTargetReached
                                ? AppColors.accentWarm
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Vertical segmented equalizer-bar metric row with optional tap handler
/// (used e.g. to adjust active session start time).
class EqualizerMetricRow extends StatelessWidget {
  const EqualizerMetricRow({
    super.key,
    required this.value,
    required this.label,
    required this.fillRatio,
    this.accent = AppColors.primary,
    this.onTap,
    this.trailingIcon,
    this.tooltip,
  });

  final String value;
  final String label;
  final double fillRatio;
  final Color accent;
  final VoidCallback? onTap;
  final IconData? trailingIcon;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const totalBars = 7;
    final litBars = (fillRatio.clamp(0.0, 1.0) * totalBars).round();

    Widget row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = totalBars - 1; i >= 0; i--) ...[
              Container(
                width: 11,
                height: 2.6,
                decoration: BoxDecoration(
                  color: i < litBars
                      ? accent
                      : AppColors.border.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              if (i != 0) const SizedBox(height: 2),
            ],
          ],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        maxLines: 1,
                        style: textTheme.titleSmall?.copyWith(
                          fontFamily: AppColors.fontDisplay,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  if (trailingIcon != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      trailingIcon,
                      size: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 1),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (onTap == null) return row;

    row = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
          child: row,
        ),
      ),
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: row);
    }
    return row;
  }
}

class _ChronographRingPainter extends CustomPainter {
  const _ChronographRingPainter({
    required this.progress,
    required this.isActive,
    required this.isTargetReached,
  });

  final double progress;
  final bool isActive;
  final bool isTargetReached;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 11.5;
    final center = Offset(size.width / 2, size.height / 2);
    final outerBezelR = math.min(size.width, size.height) / 2 - 1.5;
    final radius = outerBezelR - 7.5 - strokeWidth / 2;

    // 60-tick precision horology bezel outside the main progress ring
    final majorTickPaint = Paint()
      ..color = AppColors.primaryMuted.withValues(alpha: 0.85)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final minorTickPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.75)
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 60; i++) {
      final isMajor = i % 5 == 0;
      final angle = -math.pi / 2 + (i * 2 * math.pi / 60);
      final innerR = outerBezelR - (isMajor ? 4.8 : 2.8);
      canvas.drawLine(
        Offset(
          center.dx + innerR * math.cos(angle),
          center.dy + innerR * math.sin(angle),
        ),
        Offset(
          center.dx + outerBezelR * math.cos(angle),
          center.dy + outerBezelR * math.sin(angle),
        ),
        isMajor ? majorTickPaint : minorTickPaint,
      );
    }

    // Recessed inner dial well with subtle concentric hair-ring
    final innerAccent = isTargetReached
        ? AppColors.accentWarm
        : AppColors.primary;
    final wellRadius = radius - strokeWidth * 0.65;
    final dialPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.surfaceTint(
            innerAccent,
            isActive ? 0.14 : 0.05,
            AppColors.surface,
          ),
          AppColors.background,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: wellRadius));
    canvas.drawCircle(center, wellRadius, dialPaint);
    canvas.drawCircle(
      center,
      wellRadius - 4,
      Paint()
        ..color = AppColors.border.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    // Base dark ring track
    final trackPaint = Paint()
      ..color = const Color(0xFF252B28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final arcRect = Rect.fromCircle(center: center, radius: radius);

    // Dual-tone resting segments when idle
    if (!isActive || progress <= 0) {
      final sageHint = Paint()
        ..color = AppColors.primary.withValues(alpha: 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(arcRect, -math.pi * 0.42, math.pi * 0.38, false, sageHint);

      final sandHint = Paint()
        ..color = AppColors.accentWarm.withValues(alpha: 0.34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(arcRect, math.pi * 0.28, math.pi * 0.34, false, sandHint);
      return;
    }

    final clamped = progress.clamp(0.0, 1.0);
    final sweepAngle = 2 * math.pi * clamped;

    // Companion Warm Sand eating-window tail segment
    if (clamped < 0.85) {
      final tailStart = -math.pi / 2 + sweepAngle + 0.17;
      final tailSweep = math.min(0.44, (2 * math.pi - sweepAngle) - 0.34);
      if (tailSweep > 0.08) {
        final tailPaint = Paint()
          ..color = AppColors.accentWarm.withValues(alpha: 0.52)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(arcRect, tailStart, tailSweep, false, tailPaint);
      }
    }

    final startColor = AppColors.primaryDark;
    final endColor = isTargetReached
        ? AppColors.accentWarm
        : AppColors.primaryBright;
    final glowColor = isTargetReached
        ? AppColors.accentWarm
        : AppColors.primary;

    // Luminous halo behind active arc (isolated inside RepaintBoundary)
    final glowPaint = Paint()
      ..color = glowColor.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 4
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawArc(arcRect, -math.pi / 2, sweepAngle, false, glowPaint);

    // Main gradient progress arc
    final progressPaint = Paint()
      ..shader = SweepGradient(
        colors: [startColor, AppColors.primary, endColor, startColor],
        stops: const [0.0, 0.45, 0.96, 1.0],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(arcRect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, -math.pi / 2, sweepAngle, false, progressPaint);

    if (clamped < 0.98) {
      canvas.drawCircle(
        Offset(center.dx, center.dy - radius),
        strokeWidth / 2,
        Paint()..color = startColor,
      );
    }

    // Jewel-set leading indicator pin
    final endAngle = -math.pi / 2 + sweepAngle;
    final tipCenter = Offset(
      center.dx + radius * math.cos(endAngle),
      center.dy + radius * math.sin(endAngle),
    );
    canvas.drawCircle(
      tipCenter,
      strokeWidth / 2 + 1.2,
      Paint()..color = endColor,
    );
    canvas.drawCircle(tipCenter, 3.0, Paint()..color = AppColors.onPrimary);
  }

  @override
  bool shouldRepaint(covariant _ChronographRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isActive != isActive ||
        oldDelegate.isTargetReached != isTargetReached;
  }
}
