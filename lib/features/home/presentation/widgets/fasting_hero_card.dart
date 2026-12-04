import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/ambient_canvas.dart';
import '../../../../shared/widgets/confirmation_dialog.dart';
import '../../../fasting/application/fasting_controller.dart';
import '../../../fasting/application/fasting_scope.dart';
import '../../../fasting/presentation/session_summary_screen.dart';
import 'fasting_timer.dart';

/// Top-lit beveled hero card housing the chronograph dial, 3 equalizer
/// metric rows (with inline start-time adjustment when active), and pill CTA.
/// Automatically pauses its 1-second UI ticker when the app is backgrounded.
class FastingHeroCard extends StatefulWidget {
  const FastingHeroCard({super.key});

  @override
  State<FastingHeroCard> createState() => _FastingHeroCardState();
}

class _FastingHeroCardState extends State<FastingHeroCard>
    with WidgetsBindingObserver {
  Timer? _ticker;
  bool _appForeground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (_appForeground == foreground) return;
    _appForeground = foreground;
    _syncTicker();
    if (foreground && mounted) setState(() {});
  }

  void _syncTicker() {
    final shouldTick = _appForeground && FastingScope.of(context).isFasting;
    if (shouldTick && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!shouldTick && _ticker != null) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _adjustStartTime(FastingController controller) async {
    final session = controller.activeSession;
    if (session == null) return;
    unawaited(HapticFeedback.selectionClick());

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        final now = controller.now();
        final currentStart = controller.activeSession?.startAt ?? session.startAt;

        void shiftBy(Duration offset) {
          final base = controller.activeSession?.startAt ?? currentStart;
          controller.adjustActiveStartTime(base.add(offset));
          Navigator.of(sheetContext).pop();
        }

        Future<void> pickExactTime() async {
          final picked = await showTimePicker(
            context: sheetContext,
            initialTime: TimeOfDay.fromDateTime(currentStart),
          );
          if (picked == null || !sheetContext.mounted) return;
          var candidate = DateTime(
            now.year,
            now.month,
            now.day,
            picked.hour,
            picked.minute,
          );
          if (candidate.isAfter(now)) {
            candidate = candidate.subtract(const Duration(days: 1));
          }
          controller.adjustActiveStartTime(candidate);
          Navigator.of(sheetContext).pop();
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Adjust start time',
                  style: textTheme.titleLarge?.copyWith(
                    fontFamily: AppColors.fontDisplay,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Started ${formatWhen(currentStart, now)} · '
                  'Move back if you began fasting earlier.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in const [
                      ('-15 m', Duration(minutes: -15)),
                      ('-30 m', Duration(minutes: -30)),
                      ('-1 h', Duration(hours: -1)),
                      ('-2 h', Duration(hours: -2)),
                    ])
                      ActionChip(
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.borderHighlight),
                        labelStyle: textTheme.labelMedium?.copyWith(
                          color: AppColors.primaryBright,
                          fontWeight: FontWeight.w700,
                        ),
                        label: Text(entry.$1),
                        onPressed: () => shiftBy(entry.$2),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: pickExactTime,
                  icon: const Icon(Icons.access_time_rounded, size: 18),
                  label: const Text('Pick exact clock time'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _end(FastingController controller) async {
    unawaited(HapticFeedback.lightImpact());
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
    final isActive = session != null;
    final reached = session != null && session.reachedTarget(now);
    final progress = session?.progress(now) ?? 0.0;
    final glowColor = reached ? AppColors.accentWarm : AppColors.primary;

    final timerWidget = session == null
        ? FastingTimer(
            statusLabel: 'Not fasting',
            timeText: '00:00:00',
            progress: 0,
            caption: 'Target ${plan.fastingHours} h',
          )
        : FastingTimer(
            statusLabel: 'Fasting',
            timeText: formatClock(session.elapsed(now)),
            progress: progress,
            caption: reached
                ? 'Target reached'
                : '${formatDuration(session.remaining(now))} left',
            isActive: true,
            isTargetReached: reached,
          );

    final metricsColumn = session == null
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              EqualizerMetricRow(
                value: '${plan.fastingHours} h',
                label: 'Fast goal',
                fillRatio: plan.fastingHours / 24,
                accent: AppColors.primary,
              ),
              const SizedBox(height: 14),
              EqualizerMetricRow(
                value: '${plan.eatingHours} h',
                label: 'Eat window',
                fillRatio: plan.eatingHours / 24,
                accent: AppColors.accentWarm,
              ),
              const SizedBox(height: 14),
              EqualizerMetricRow(
                value: '${(plan.fastingHours / 24 * 100).round()}%',
                label: 'Daily ratio',
                fillRatio: plan.fastingHours / 24,
                accent: AppColors.primaryBright,
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              EqualizerMetricRow(
                value: formatWhen(session.startAt, now),
                label: 'Started',
                fillRatio: 1.0,
                accent: AppColors.primary,
                trailingIcon: Icons.edit_outlined,
                tooltip: 'Adjust start time',
                onTap: () => _adjustStartTime(controller),
              ),
              const SizedBox(height: 14),
              EqualizerMetricRow(
                value: formatWhen(session.targetEndAt, now),
                label: 'Target end',
                fillRatio: reached ? 1.0 : 0.55,
                accent: AppColors.accentWarm,
              ),
              const SizedBox(height: 14),
              EqualizerMetricRow(
                value: '${(progress * 100).round()}%',
                label: 'Completed',
                fillRatio: progress.clamp(0.15, 1.0),
                accent: reached
                    ? AppColors.accentWarm
                    : AppColors.primaryBright,
              ),
            ],
          );

    return BeveledCard(
      accent: glowColor,
      accentStrength: isActive ? 0.16 : 0.08,
      highlightBorder: isActive,
      radius: 28,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final sideBySide =
                  constraints.maxWidth >= 285 && textScale <= 1.35;
              if (sideBySide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 11,
                      child: Center(child: timerWidget),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 9,
                      child: metricsColumn,
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  timerWidget,
                  const SizedBox(height: 14),
                  metricsColumn,
                ],
              );
            },
          ),
          if (reached) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: AppColors.accentWarmSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.accentWarm.withValues(alpha: 0.34),
                ),
              ),
              child: Text(
                'You can keep going or end the session whenever you like.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.accentWarm,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (session == null)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: () {
                  unawaited(HapticFeedback.mediumImpact());
                  controller.startFasting();
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.play_arrow_rounded, size: 22),
                    SizedBox(width: 6),
                    Flexible(child: Text('Start Fasting')),
                  ],
                ),
              ),
            )
          else ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  backgroundColor: AppColors.surfaceElevated,
                  foregroundColor: AppColors.primaryBright,
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.48),
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: () => _end(controller),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.stop_circle_outlined, size: 20),
                    SizedBox(width: 8),
                    Flexible(child: Text('End Fasting')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 2),
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => _cancel(controller),
              child: const Text('Cancel session'),
            ),
          ],
        ],
      ),
    );
  }
}
