import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import '../../features/widget/data/home_widget_sync.dart';

/// Expressive stopwatch mascot ("Fasty") drawn cleanly in vector canvas,
/// matching the native Android home screen widget drawables.
///
/// When [interactive] is true, tapping Fasty triggers a cheerful hop and
/// stopwatch-ear wiggle that settles back cleanly.
class FastyMascot extends StatefulWidget {
  const FastyMascot({
    super.key,
    required this.mood,
    this.size = 64,
    this.interactive = false,
  });

  final WidgetMood mood;
  final double size;
  final bool interactive;

  @override
  State<FastyMascot> createState() => _FastyMascotState();
}

class _FastyMascotState extends State<FastyMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cheerController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(covariant FastyMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood && !AppMotion.reduceMotion(context)) {
      _cheerController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _cheerController.dispose();
    super.dispose();
  }

  void _cheer() {
    if (AppMotion.reduceMotion(context)) return;
    _cheerController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final painted = AnimatedBuilder(
      animation: _cheerController,
      builder: (context, _) {
        final t = _cheerController.value;
        final hop = math.sin(t * math.pi);
        final tilt = math.sin(t * math.pi * 2) * 0.08;
        return Transform.translate(
          offset: Offset(0, -5.0 * hop),
          child: Transform.rotate(
            angle: tilt,
            child: Transform.scale(
              scale: 1.0 + 0.07 * hop,
              child: CustomPaint(
                size: Size.square(widget.size),
                painter: _FastyPainter(mood: widget.mood, cheer: hop),
              ),
            ),
          ),
        );
      },
    );

    if (!widget.interactive) return painted;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _cheer,
      child: painted,
    );
  }
}

class _FastyPainter extends CustomPainter {
  const _FastyPainter({required this.mood, this.cheer = 0.0});

  final WidgetMood mood;
  final double cheer;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.5, h * 0.56);
    final bodyRadius = w * 0.36;
    final earLift = h * 0.022 * cheer;

    final ringColor = mood == WidgetMood.targetReached
        ? AppColors.accentWarm
        : AppColors.primary;
    final bodyColor = mood == WidgetMood.targetReached
        ? AppColors.accentWarmSoft
        : AppColors.primarySoft;

    // Top stopwatch crown & button ears
    final earPaint = Paint()..color = ringColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.12 - earLift * 0.6),
          width: w * 0.18,
          height: h * 0.09,
        ),
        Radius.circular(w * 0.045),
      ),
      earPaint,
    );
    canvas.drawCircle(
      Offset(w * 0.25, h * 0.23 - earLift),
      w * 0.065,
      Paint()..color = ringColor,
    );
    canvas.drawCircle(
      Offset(w * 0.75, h * 0.23 - earLift),
      w * 0.065,
      Paint()..color = ringColor,
    );

    // Ring body
    canvas.drawCircle(center, bodyRadius, Paint()..color = bodyColor);
    canvas.drawCircle(
      center,
      bodyRadius,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.075,
    );

    // Sporty focus headband when actively fasting
    if (mood == WidgetMood.fasting) {
      final bandRect = Rect.fromCircle(
        center: center,
        radius: bodyRadius * 0.88,
      );
      final bandPaint = Paint()
        ..color = AppColors.primaryMuted
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.065
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        bandRect,
        -math.pi * 0.84,
        math.pi * 0.68,
        false,
        bandPaint,
      );
    }

    // Expressive eyes
    final leftEye = Offset(w * 0.39, h * 0.53);
    final rightEye = Offset(w * 0.61, h * 0.53);
    final happyEyes =
        mood == WidgetMood.targetReached ||
        mood == WidgetMood.doneToday ||
        cheer > 0.35;

    if (happyEyes) {
      // Happy upward curved eyes (^ ^)
      final eyeArc = Paint()
        ..color = AppColors.textPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.05
        ..strokeCap = StrokeCap.round;
      for (final eyeCenter in [leftEye, rightEye]) {
        canvas.drawArc(
          Rect.fromCenter(center: eyeCenter, width: w * 0.12, height: h * 0.09),
          -math.pi * 0.9,
          math.pi * 0.8,
          false,
          eyeArc,
        );
      }
    } else {
      // Bright eyes with shine dots
      final eyePaint = Paint()..color = AppColors.textPrimary;
      final shinePaint = Paint()..color = ringColor;
      final eyeR = w * 0.056;
      for (final eyeCenter in [leftEye, rightEye]) {
        canvas.drawCircle(eyeCenter, eyeR, eyePaint);
        canvas.drawCircle(
          Offset(eyeCenter.dx - eyeR * 0.25, eyeCenter.dy - eyeR * 0.28),
          eyeR * 0.34,
          shinePaint,
        );
      }
      if (mood == WidgetMood.fasting) {
        // Determined little brow lines
        final browPaint = Paint()
          ..color = AppColors.textPrimary
          ..strokeWidth = w * 0.036
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(leftEye.dx - w * 0.05, leftEye.dy - h * 0.08),
          Offset(leftEye.dx + w * 0.04, leftEye.dy - h * 0.065),
          browPaint,
        );
        canvas.drawLine(
          Offset(rightEye.dx + w * 0.05, rightEye.dy - h * 0.08),
          Offset(rightEye.dx - w * 0.04, rightEye.dy - h * 0.065),
          browPaint,
        );
      }
    }

    // Cheek blush
    final blushColor = mood == WidgetMood.targetReached
        ? AppColors.accentWarm.withValues(alpha: 0.40)
        : AppColors.primary.withValues(alpha: 0.32);
    canvas.drawCircle(
      Offset(w * 0.31, h * 0.61),
      w * 0.04 * (1.0 + 0.18 * cheer),
      Paint()..color = blushColor,
    );
    canvas.drawCircle(
      Offset(w * 0.69, h * 0.61),
      w * 0.04 * (1.0 + 0.18 * cheer),
      Paint()..color = blushColor,
    );

    // Smile mouth
    final mouthPaint = Paint()
      ..color = AppColors.textPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.63),
        width: w * 0.16,
        height:
            (mood == WidgetMood.targetReached ? h * 0.11 : h * 0.08) +
            h * 0.03 * cheer,
      ),
      0.15 * math.pi,
      0.70 * math.pi,
      false,
      mouthPaint,
    );

    // Sparkles for goal reached or interactive cheer
    if (mood == WidgetMood.targetReached || cheer > 0.25) {
      final sparkleAlpha = mood == WidgetMood.targetReached
          ? 1.0
          : cheer.clamp(0.0, 1.0);
      final sparkle = Paint()
        ..color = ringColor.withValues(alpha: sparkleAlpha);
      canvas.drawCircle(
        Offset(w * 0.15, h * 0.38 - earLift * 0.8),
        w * 0.032,
        sparkle,
      );
      canvas.drawCircle(
        Offset(w * 0.87, h * 0.36 - earLift * 0.8),
        w * 0.038,
        sparkle,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FastyPainter oldDelegate) =>
      oldDelegate.mood != mood || oldDelegate.cheer != cheer;
}
