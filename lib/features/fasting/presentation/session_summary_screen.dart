import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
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
        automaticallyImplyLeading: false,
        title: const Text('Session summary'),
      ),
      body: SafeArea(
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
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                            child: SessionDetails(session: session),
                          ),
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
    );
  }
}

/// Calm spring pop + expanding ring bloom when a completed fast is recorded.
class _SummaryCheckBadge extends StatelessWidget {
  const _SummaryCheckBadge();

  @override
  Widget build(BuildContext context) {
    final reduceMotion = AppMotion.reduceMotion(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 480);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: reduceMotion ? 1.0 : 0.0, end: 1.0),
      duration: duration,
      curve: Curves.linear,
      builder: (context, raw, _) {
        final springScale = reduceMotion
            ? 1.0
            : 0.68 + 0.32 * AppMotion.gentleSpring.transform(raw);
        final rippleProgress = AppMotion.standard.transform(raw);

        return CustomPaint(
          painter: _BloomRipplePainter(progress: rippleProgress),
          child: Transform.scale(
            scale: springScale,
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.40),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 34,
                color: AppColors.primaryBright,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BloomRipplePainter extends CustomPainter {
  const _BloomRipplePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0.0 || p >= 0.999) return;
    final center = size.center(Offset.zero);
    final baseRadius = size.shortestSide / 2;
    final rippleRadius = baseRadius * (1.0 + 0.46 * p);
    final alpha = 0.28 * (1.0 - p);
    canvas.drawCircle(
      center,
      rippleRadius,
      Paint()
        ..color = AppColors.primary.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * (1.0 - 0.5 * p),
    );
  }

  @override
  bool shouldRepaint(_BloomRipplePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
