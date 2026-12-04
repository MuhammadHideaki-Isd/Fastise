import '../../../fasting/presentation/edit_session_screen.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/confirmation_dialog.dart';
import '../../../fasting/application/fasting_controller.dart';
import '../../../fasting/application/fasting_scope.dart';
import '../../../fasting/presentation/session_summary_screen.dart';

/// The dominant Home card: time left in large type, when you can eat, a
/// start-to-target timeline with real clock times, and the main action.
class FastingHeroCard extends StatefulWidget {
  const FastingHeroCard({super.key});

  @override
  State<FastingHeroCard> createState() => _FastingHeroCardState();
}

class _FastingHeroCardState extends State<FastingHeroCard> {
  Timer? _ticker;

  /// Called whenever the controller notifies (InheritedNotifier dependency).
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final fasting = FastingScope.of(context).isFasting;
    if (fasting && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!fasting) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Confirm -> save end time + actual duration -> show the summary.
  /// Dismissing the dialog leaves the session untouched.
  Future<void> _end(FastingController controller) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'End this fast?',
      message: 'Your session will be saved with its actual duration.',
      confirmLabel: 'End session',
      cancelLabel: 'Keep fasting',
    );
    if (!confirmed || !mounted) return;
    final done = controller.endFasting();
    if (done == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SessionSummaryScreen(session: done),
      ),
    );
  }

  Future<void> _cancel(FastingController controller) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Discard this session?',
      message: 'It will not be saved to your history.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep fasting',
      isDestructive: true,
    );
    if (confirmed && mounted) controller.cancelFasting();
  }

  @override
  Widget build(BuildContext context) {
    final FastingController controller = FastingScope.of(context);
    final session = controller.activeSession;
    final plan = controller.selectedPlan;
    final now = controller.now();
    final theme = Theme.of(context);
    final reached = session != null && session.reachedTarget(now);

    // The fast this card describes: the running one, or one starting now.
    final start = session?.startAt ?? now;
    final target = session?.targetEndAt ?? now.add(plan.fastingDuration);
    final progress = session?.progress(now) ?? 0.0;

    final String big;
    final String inRing;
    final String sideTop;
    final String caption;
    if (session == null) {
      big = '${plan.fastingHours} h';
      inRing = 'target';
      sideTop = 'If you start now';
      caption = '${plan.eatingHours} h eating window';
    } else if (reached) {
      big = _hoursMinutes(session.elapsed(now));
      inRing = 'Target reached';
      sideTop = 'Started';
      caption = '${formatClock(session.elapsed(now))} elapsed';
    } else {
      big = _hoursMinutes(session.remaining(now));
      inRing = 'left';
      sideTop = 'Started';
      caption = '${formatClock(session.elapsed(now))} elapsed';
    }

    const onCard = AppColors.onPrimary;
    final label = theme.textTheme.bodyMedium?.copyWith(color: onCard);
    // Right-hand column of the card: one size up so it reads at a glance.
    final sideLabel = theme.textTheme.bodyLarge?.copyWith(color: onCard);
    final value = theme.textTheme.titleLarge?.copyWith(
      fontFamily: AppColors.fontDisplay,
      fontWeight: FontWeight.w700,
      color: onCard,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(28),
      ),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            session == null
                ? '${plan.name} plan'
                : '${session.planNameSnapshot} fast',
            style: label?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, box) {
              final ring = math.min(156.0, box.maxWidth * 0.48);
              return Row(
                children: [
                  Semantics(
                    label: session == null
                        ? 'Not started'
                        : '${(progress * 100).round()}% of target',
                    child: SizedBox.square(
                      dimension: ring,
                      child: CustomPaint(
                        painter: _RingPainter(
                          progress: progress,
                          showEnd: session != null,
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(ring * 0.17),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  big,
                                  maxLines: 1,
                                  style: theme.textTheme.displaySmall?.copyWith(
                                    fontFamily: AppColors.fontDisplay,
                                    fontWeight: FontWeight.w700,
                                    color: onCard,
                                    height: 1.0,
                                    letterSpacing: -1,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  inRing,
                                  maxLines: 1,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: onCard,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(sideTop, style: sideLabel),
                        if (session != null) ...[
                          const SizedBox(height: 2),
                          Text(formatTime(start), style: value),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            // The one icon on the card: ochre marks the
                            // eating window (bone on ochre is 4.6:1).
                            Container(
                              width: 30,
                              height: 30,
                              decoration: const BoxDecoration(
                                color: AppColors.accentWarm,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.restaurant_rounded,
                                size: 17,
                                color: AppColors.onAccentWarm,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              // Shrinks rather than wraps on narrow phones.
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  reached
                                      ? 'eat any time'
                                      : 'eat at ${formatTime(target)}',
                                  maxLines: 1,
                                  style: value,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          caption,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: onCard,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 52),
                backgroundColor: AppColors.onPrimary,
                foregroundColor: AppColors.primaryDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              onPressed: session == null
                  ? controller.startFasting
                  : () => _end(controller),
              child: Text(session == null ? 'Start Fasting' : 'End Fasting'),
            ),
          ),
          if (session != null)
            // Wrap, not Row: on small phones with large text the two
            // buttons stack instead of overflowing.
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: onCard,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const EditSessionScreen(),
                    ),
                  ),
                  child: const Text('Edit start'),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: onCard,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => _cancel(controller),
                  child: const Text('Cancel session'),
                ),
              ],
            )
          else
            const SizedBox(height: 8),
        ],
      ),
    );
  }
}

String _hoursMinutes(Duration d) =>
    '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}';

/// Progress ring for the green card: bone arc on a light green track
/// (3.7:1), starting at 12 o'clock, with a dot marking now.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.showEnd});

  final double progress;
  final bool showEnd;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final p = progress.clamp(0.0, 1.0);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.ringTrack
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (p > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * p,
        false,
        Paint()
          ..color = AppColors.onPrimary
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
    }
    if (showEnd) {
      final angle = -math.pi / 2 + 2 * math.pi * p;
      final dot = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      canvas.drawCircle(
        dot,
        stroke * 0.85,
        Paint()..color = AppColors.onPrimary,
      );
      canvas.drawCircle(
        dot,
        stroke * 0.85,
        Paint()
          ..color = AppColors.primaryDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.showEnd != showEnd;
}
