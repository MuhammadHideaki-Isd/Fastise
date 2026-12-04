import '../../../fasting/presentation/edit_session_screen.dart';
import 'dart:async';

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
    final String caption;
    final String sideTop;
    if (session == null) {
      big = '${plan.fastingHours} h';
      caption = '${plan.eatingHours} h eating window';
      sideTop = 'If you start now';
    } else if (reached) {
      big = _hoursMinutes(session.elapsed(now));
      caption = '${formatClock(session.elapsed(now))} elapsed';
      sideTop = 'Target reached';
    } else {
      big = _hoursMinutes(session.remaining(now));
      caption = '${formatClock(session.elapsed(now))} elapsed';
      sideTop = 'left';
    }

    const onCard = AppColors.onPrimary;
    final label = theme.textTheme.bodyMedium?.copyWith(color: onCard);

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
          const SizedBox(height: 6),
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
                        big,
                        maxLines: 1,
                        style: theme.textTheme.displayMedium?.copyWith(
                          fontFamily: AppColors.fontDisplay,
                          fontWeight: FontWeight.w700,
                          color: onCard,
                          height: 1.0,
                          letterSpacing: -1.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      caption,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: onCard,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sideTop, style: label),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The one icon on the card: ochre marks the eating
                        // window (bone on ochre is 4.6:1).
                        Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            color: AppColors.accentWarm,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.restaurant_rounded,
                            size: 15,
                            color: AppColors.onAccentWarm,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            reached
                                ? 'eat any time'
                                : 'eat at ${formatTime(target)}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontFamily: AppColors.fontDisplay,
                              fontWeight: FontWeight.w700,
                              color: onCard,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _Timeline(
            progress: progress,
            startLabel: formatTime(start),
            endLabel: formatTime(target),
            showNow: session != null,
          ),
          const SizedBox(height: 18),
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

/// Start-to-target strip with real clock times at both ends and a marker
/// for now. Bone fill on a light green track (3.7:1).
class _Timeline extends StatelessWidget {
  const _Timeline({
    required this.progress,
    required this.startLabel,
    required this.endLabel,
    required this.showNow,
  });

  final double progress;
  final String startLabel;
  final String endLabel;
  final bool showNow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.bodyMedium?.copyWith(
      color: AppColors.onPrimary,
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final p = progress.clamp(0.0, 1.0);
    return Semantics(
      label: 'From $startLabel to $endLabel, ${(p * 100).round()}% done',
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          const knob = 20.0;
          final x = (w - knob) * p;
          return Column(
            children: [
              SizedBox(
                height: knob,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.timelineTrack,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    Container(
                      width: x + knob / 2,
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.onPrimary,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    if (showNow)
                      Positioned(
                        left: x,
                        child: Container(
                          width: knob,
                          height: knob,
                          decoration: BoxDecoration(
                            color: AppColors.onPrimary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primaryDark,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Stack(
                children: [
                  Row(
                    children: [
                      Text(startLabel, style: labelStyle),
                      const Spacer(),
                      Text(endLabel, style: labelStyle),
                    ],
                  ),
                  // "Now" under the marker, unless it would sit on top of a
                  // clock label at either end.
                  if (showNow && p > 0.18 && p < 0.82)
                    Positioned(
                      left: (x + knob / 2 - 24).clamp(0, w - 48),
                      width: 48,
                      child: Text(
                        'Now',
                        textAlign: TextAlign.center,
                        style: labelStyle?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
