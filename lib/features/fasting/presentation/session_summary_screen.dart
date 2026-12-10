import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../shared/widgets/ambient_canvas.dart';
import '../../../shared/widgets/editorial_surfaces.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../domain/fasting_session.dart';
import 'session_details.dart';

class SessionSummaryScreen extends StatelessWidget {
  const SessionSummaryScreen({super.key, required this.session});

  final FastingSession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: const Text('Session summary'),
      ),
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
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                      children: [
                        const Center(child: _SummaryCheckBadge()),
                        const SizedBox(height: 18),
                        StaggeredEntrance(
                          index: 1,
                          child: Column(
                            children: [
                              Text(
                                'Fast recorded',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontFamily: AppColors.fontDisplay,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Here is what you logged. It has been saved to History.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        StaggeredEntrance(
                          index: 2,
                          child: EditorialCard(
                            radius: 24,
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                            child: SessionDetails(session: session),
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
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Done'),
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

/// Spring pop + expanding constellation bokeh bloom when a fast is recorded.
class _SummaryCheckBadge extends StatelessWidget {
  const _SummaryCheckBadge();

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 620);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: reduceMotion ? 1.0 : 0.0, end: 1.0),
      duration: duration,
      curve: Curves.linear,
      builder: (context, raw, _) {
        final springScale = reduceMotion
            ? 1.0
            : 0.66 + 0.34 * AppMotion.gentleSpring.transform(raw);
        final rippleProgress = AppMotion.standard.transform(raw);

        return SizedBox(
          width: 124,
          height: 124,
          child: CustomPaint(
            painter: _ConstellationBloomPainter(progress: rippleProgress),
            child: Center(
              child: Transform.scale(
                scale: springScale,
                child: Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.42),
                      width: 1.6,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.shadow,
                        blurRadius: 12,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 35,
                    color: AppColors.primaryBright,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ConstellationBloomPainter extends CustomPainter {
  const _ConstellationBloomPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0.001) return;
    final center = size.center(Offset.zero);
    final innerR = 37.0;

    // Expanding ripple ring during entrance
    if (p < 0.995) {
      final rippleRadius = innerR * (1.0 + 0.65 * p);
      final alpha = 0.30 * (1.0 - p);
      canvas.drawCircle(
        center,
        rippleRadius,
        Paint()
          ..color = AppColors.primary.withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0 * (1.0 - 0.5 * p),
      );
    }

    // Permanent delicate halo of 16 Bone & Forest bokeh dots settled around badge
    const count = 16;
    for (var i = 0; i < count; i++) {
      final angle = -math.pi / 2 + (i / count) * 2 * math.pi;
      final band = (i.isEven ? 48.0 : 55.0) * (0.72 + 0.28 * p);
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * band;
      final dotR = (i % 3 == 0 ? 3.4 : 2.3) * p;
      final color = switch (i % 3) {
        0 => AppColors.primary,
        1 => AppColors.accentWarm,
        _ => AppColors.borderHighlight,
      };
      canvas.drawCircle(
        pos,
        dotR,
        Paint()..color = color.withValues(alpha: (i % 3 == 2 ? 0.55 : 0.42) * p),
      );
    }
  }

  @override
  bool shouldRepaint(_ConstellationBloomPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
