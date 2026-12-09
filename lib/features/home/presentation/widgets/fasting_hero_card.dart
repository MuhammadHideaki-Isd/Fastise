import '../../../fasting/presentation/edit_session_screen.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/confirmation_dialog.dart';
import '../../../../shared/widgets/motion_primitives.dart';
import '../../../fasting/application/fasting_controller.dart';
import '../../../fasting/application/fasting_scope.dart';
import '../../../fasting/domain/session_edit.dart';
import '../../../fasting/presentation/session_summary_screen.dart';

/// Open-canvas Withings+ inspired Bokeh Constellation Hero Dial:
/// 126 multi-sized organic bokeh particles orbiting a soft dual-radial aura,
/// clean centered tabular display readout, and interactive touch-ripple +
/// continuous ambient shimmer animations.
class FastingHeroCard extends StatefulWidget {
  const FastingHeroCard({super.key});

  @override
  State<FastingHeroCard> createState() => _FastingHeroCardState();
}

class _FastingHeroCardState extends State<FastingHeroCard>
    with TickerProviderStateMixin {
  Timer? _ticker;
  late final AnimationController _entranceController;
  late final AnimationController _rippleController;
  late final AnimationController _ambientController;
  bool? _wasFasting;
  bool _ambientRunning = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 660),
    );
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 740),
    );
    _ambientController = AnimationController(
      vsync: this,
      duration: AppMotion.ambientOrbit,
    );
  }

  /// Called whenever the controller notifies (InheritedNotifier dependency)
  /// or ambient/accessibility settings change.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final fasting = FastingScope.of(context).isFasting;
    final reduceMotion = AppMotion.reduceMotion(context);

    if (fasting && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!fasting) {
      _ticker?.cancel();
      _ticker = null;
    }

    if (reduceMotion) {
      _entranceController.value = 1.0;
    } else if (_wasFasting == null) {
      _entranceController.forward(from: 0.0);
    } else if (_wasFasting != fasting) {
      _entranceController.forward(from: 0.25);
      _rippleController.forward(from: 0.0);
    }
    _wasFasting = fasting;

    final shouldLoop = AppMotion.liveLoopEnabled(context);
    if (shouldLoop && !_ambientRunning) {
      _ambientRunning = true;
      _ambientController.repeat();
    } else if (!shouldLoop && _ambientRunning) {
      _ambientRunning = false;
      _ambientController.stop();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _entranceController.dispose();
    _rippleController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  void _triggerRipple() {
    if (AppMotion.reduceMotion(context)) return;
    unawaited(HapticFeedback.selectionClick());
    _rippleController.forward(from: 0.0);
  }

  /// Confirm -> save end time + actual duration -> show the summary.
  /// Dismissing the dialog leaves the session untouched.
  Future<void> _end(FastingController controller) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'End this fast?',
      message: controller.activeRunsTooLong
          ? 'This fast ran over 24 hours, so it is saved as 24 hours. '
                'You can correct the end time in History.'
          : 'Your session will be saved with its actual duration.',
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

  /// Tells the user why a start-time shift was refused (e.g. it would
  /// overlap a fast in History). Nothing changes in that case.
  void _showEditError(SessionEditError? error) {
    if (error == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error.message)));
  }

  Future<void> _adjustStartTime(FastingController controller) async {
    final active = controller.activeSession;
    if (active == null) return;
    final reduceMotion = AppMotion.reduceMotion(context);

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : AppMotion.medium,
        reverseDuration: reduceMotion ? Duration.zero : AppMotion.short,
        curve: AppMotion.standard,
        reverseCurve: AppMotion.exit,
      ),
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        final now = controller.now();
        final currentStart =
            controller.activeSession?.startAt ?? active.startAt;

        void shiftBy(Duration delta) {
          final base = controller.activeSession?.startAt ?? currentStart;
          final error = controller.adjustActiveStartTime(base.add(delta));
          Navigator.of(sheetContext).pop();
          _showEditError(error);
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
          final error = controller.adjustActiveStartTime(candidate);
          Navigator.of(sheetContext).pop();
          _showEditError(error);
        }

        return SafeArea(
          child: SingleChildScrollView(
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
                        side: const BorderSide(
                          color: AppColors.borderHighlight,
                        ),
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
                TactileScale(
                  child: OutlinedButton.icon(
                    onPressed: pickExactTime,
                    icon: const Icon(Icons.access_time_rounded, size: 18),
                    label: const Text('Pick exact clock time'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final FastingController controller = FastingScope.of(context);
    final session = controller.activeSession;
    final plan = controller.selectedPlan;
    final now = controller.now();
    final theme = Theme.of(context);
    final reached = session != null && session.reachedTarget(now);

    final start = session?.startAt ?? now;
    final target = session?.targetEndAt ?? now.add(plan.fastingDuration);
    final progress = session?.progress(now) ?? 0.0;
    final idleFraction = (plan.fastingHours / 24.0).clamp(0.25, 0.96);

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

    final reduceMotion = AppMotion.reduceMotion(context);
    final ringDuration = reduceMotion ? Duration.zero : AppMotion.long;
    final mediumDuration = reduceMotion ? Duration.zero : AppMotion.medium;
    final shortDuration = reduceMotion ? Duration.zero : AppMotion.short;
    final pulseTarget = (session != null && !reduceMotion)
        ? (session.elapsed(now).inSeconds.isEven ? 1.0 : 0.0)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Open-canvas bokeh constellation halo dial (clean center, no arched date or bottom icon)
        LayoutBuilder(
          builder: (context, box) {
            final screenH = MediaQuery.sizeOf(context).height;
            final responsiveCap = (screenH * 0.34).clamp(196.0, 252.0);
            final dialSize = math.min(responsiveCap, box.maxWidth * 0.80);

            return Center(
              child: Semantics(
                label: session == null
                    ? 'Not started'
                    : '${(progress * 100).round()}% of target',
                child: SizedBox.square(
                  dimension: dialSize,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _triggerRipple,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: progress),
                      duration: ringDuration,
                      curve: AppMotion.standard,
                      builder: (context, animatedProgress, centerChild) {
                        return TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            end: session != null ? 1.0 : 0.0,
                          ),
                          duration: shortDuration,
                          curve: AppMotion.standard,
                          builder: (context, activeBlend, _) {
                            return TweenAnimationBuilder<double>(
                              tween: Tween<double>(end: pulseTarget),
                              duration: (session == null || reduceMotion)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 850),
                              curve: Curves.easeInOut,
                              builder: (context, pulse, _) {
                                return AnimatedBuilder(
                                  animation: Listenable.merge([
                                    _entranceController,
                                    _rippleController,
                                    _ambientController,
                                  ]),
                                  builder: (context, _) {
                                    return CustomPaint(
                                      painter: _BokehConstellationPainter(
                                        progress: animatedProgress,
                                        idleFraction: idleFraction,
                                        activeBlend: activeBlend,
                                        pulse: session != null ? pulse : 0.0,
                                        reached: reached,
                                        bloom: AppMotion.standard.transform(
                                          _entranceController.value,
                                        ),
                                        ripple: _rippleController.value,
                                        ambientPhase: _ambientController.value,
                                      ),
                                      child: centerChild,
                                    );
                                  },
                                );
                              },
                            );
                          },
                        );
                      },
                      child: Padding(
                        padding: EdgeInsets.all(dialSize * 0.21),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                big,
                                maxLines: 1,
                                style: theme.textTheme.displayMedium?.copyWith(
                                  fontFamily: AppColors.fontDisplay,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 48,
                                  color: AppColors.textPrimary,
                                  height: 1.0,
                                  letterSpacing: -1.8,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                inRing,
                                maxLines: 1,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontFamily: AppColors.fontDisplay,
                                  color: reached
                                      ? AppColors.accentWarmDeep
                                      : AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                caption,
                                maxLines: 1,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        // Compact schedule & eating-window capsule strip
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(18),
                      ),
                      onTap: session == null
                          ? null
                          : () => _adjustStartTime(controller),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: const BoxDecoration(
                                color: AppColors.primarySoft,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                session == null
                                    ? Icons.play_arrow_rounded
                                    : Icons.tune_rounded,
                                size: 14,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      sideTop,
                                      maxLines: 1,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                  if (session != null) ...[
                                    const SizedBox(height: 1),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        formatTime(start),
                                        maxLines: 1,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontFamily: AppColors.fontDisplay,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1, indent: 8, endIndent: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            color: AppColors.accentWarmSoft,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.restaurant_rounded,
                            size: 13,
                            color: AppColors.accentWarm,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              reached
                                  ? 'eat any time'
                                  : 'eat at ${formatTime(target)}',
                              maxLines: 1,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontFamily: AppColors.fontDisplay,
                                color: AppColors.accentWarmDeep,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: TactileScale(
            pressedScale: 0.96,
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 46),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 11,
                ),
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: session == null
                  ? () {
                      _triggerRipple();
                      controller.startFasting();
                    }
                  : () => _end(controller),
              child: Text(session == null ? 'Start Fasting' : 'End Fasting'),
            ),
          ),
        ),
        AnimatedSize(
          duration: mediumDuration,
          curve: AppMotion.standard,
          alignment: Alignment.topCenter,
          child: session != null
              ? Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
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
                            foregroundColor: AppColors.textSecondary,
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                          ),
                          onPressed: () => _cancel(controller),
                          child: const Text('Cancel session'),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity, height: 2),
        ),
      ],
    );
  }
}

String _hoursMinutes(Duration d) =>
    '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}';

class _BokehSpec {
  const _BokehSpec({
    required this.normAngle,
    required this.radiusFraction,
    required this.dotSize,
    required this.toneIndex,
    required this.phase,
    required this.baseAlpha,
  });

  /// Clockwise normalized angle from 12 o'clock (`0.0 .. 1.0`).
  final double normAngle;

  /// Fraction of outer dial radius (`0.72 .. 0.96`).
  final double radiusFraction;

  /// Base dot radius in logical pixels.
  final double dotSize;

  /// Palette tone index (`0..3`), mapped strictly to [AppColors].
  final int toneIndex;

  /// Phase offset (`0 .. 2*pi`) for organic breathing & shimmer.
  final double phase;

  /// Base resting alpha (`0.22 .. 0.62`).
  final double baseAlpha;
}

/// Generates 126 organic multi-band bokeh dots once at startup.
final List<_BokehSpec> _bokehSpecs = () {
  final rng = math.Random(4207);
  final list = <_BokehSpec>[];
  const count = 126;
  const bands = [0.755, 0.845, 0.928];

  for (var i = 0; i < count; i++) {
    final band = bands[i % 3];
    final baseNorm = (i / count + (rng.nextDouble() - 0.5) * 0.014) % 1.0;
    final norm = baseNorm < 0 ? baseNorm + 1.0 : baseNorm;
    final rFrac = band + (rng.nextDouble() - 0.5) * 0.058;
    final size = 2.5 + math.pow(rng.nextDouble(), 1.35) * 3.8;
    final tone = (i + rng.nextInt(3)) % 4;
    final phase = rng.nextDouble() * 2 * math.pi;
    final alpha = 0.24 + rng.nextDouble() * 0.36;
    list.add(
      _BokehSpec(
        normAngle: norm,
        radiusFraction: rFrac,
        dotSize: size,
        toneIndex: tone,
        phase: phase,
        baseAlpha: alpha,
      ),
    );
  }
  return list;
}();

class _BokehConstellationPainter extends CustomPainter {
  const _BokehConstellationPainter({
    required this.progress,
    required this.idleFraction,
    required this.activeBlend,
    required this.pulse,
    required this.reached,
    required this.bloom,
    required this.ripple,
    required this.ambientPhase,
  });

  final double progress;
  final double idleFraction;
  final double activeBlend;
  final double pulse;
  final bool reached;
  final double bloom;
  final double ripple;
  final double ambientPhase;

  Color _toneColor(int toneIndex, {required bool lit}) {
    if (reached && lit) {
      return switch (toneIndex) {
        0 => AppColors.accentWarm,
        1 => AppColors.primary,
        2 => Color.alphaBlend(
          AppColors.accentWarm.withValues(alpha: 0.45),
          AppColors.errorSoft,
        ),
        _ => AppColors.accentWarmDeep,
      };
    }
    return switch (toneIndex) {
      0 => AppColors.primary,
      1 => AppColors.accentWarm,
      2 => Color.alphaBlend(
        AppColors.error.withValues(alpha: 0.24),
        AppColors.errorSoft,
      ),
      _ => lit ? AppColors.primaryDark : AppColors.borderHighlight,
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outerRadius = size.shortestSide / 2;
    final innerRadius = outerRadius * 0.655;
    final ambientAngle = ambientPhase * 2 * math.pi;

    // 1. Soft dual-radial inner pastel aura (100% Bone & Forest tokens)
    final auraOffsetA =
        center +
        Offset(
          math.cos(ambientAngle - math.pi * 0.75),
          math.sin(ambientAngle - math.pi * 0.75),
        ) *
            (innerRadius * 0.28);
    final auraOffsetB =
        center +
        Offset(
          math.cos(ambientAngle + math.pi * 0.22),
          math.sin(ambientAngle + math.pi * 0.22),
        ) *
            (innerRadius * 0.30);

    canvas.drawCircle(
      center,
      innerRadius,
      Paint()..color = AppColors.surfaceElevated.withValues(alpha: 0.72),
    );
    canvas.drawCircle(
      auraOffsetA,
      innerRadius * 0.88,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.accentWarm.withValues(alpha: 0.13),
            AppColors.accentWarmSoft.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: auraOffsetA, radius: innerRadius * 0.88),
        ),
    );
    canvas.drawCircle(
      auraOffsetB,
      innerRadius * 0.90,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.13),
            AppColors.primarySoft.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: auraOffsetB, radius: innerRadius * 0.90),
        ),
    );

    // Whisper-thin inner circle framing the readout
    canvas.drawCircle(
      center,
      innerRadius,
      Paint()
        ..color = AppColors.borderHighlight.withValues(alpha: 0.62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // 2. 126 Multi-band Bokeh Constellation Particles
    final activeSweep = activeBlend > 0.02
        ? progress.clamp(0.0, 1.0)
        : idleFraction;
    final rippleActive = ripple > 0.001 && ripple < 0.999;

    for (final spec in _bokehSpecs) {
      // Angular staggered bloom on entrance
      final localBloom =
          ((bloom - spec.normAngle * 0.22) / 0.78).clamp(0.0, 1.0);
      if (localBloom <= 0.01) continue;

      final isLit = activeBlend > 0.02 && spec.normAngle <= activeSweep;
      final isPreview = activeBlend <= 0.02 && spec.normAngle <= idleFraction;

      // Ambient shimmer wave
      final shimmer =
          0.5 + 0.5 * math.sin(ambientAngle * 2 + spec.phase);

      // Interactive touch-ripple shockwave sweeping clockwise around the halo
      var rippleBoost = 0.0;
      if (rippleActive) {
        final dist = (spec.normAngle - ripple).abs();
        final wrappedDist = math.min(dist, 1.0 - dist);
        if (wrappedDist < 0.16) {
          rippleBoost =
              math.cos((wrappedDist / 0.16) * (math.pi / 2)) *
              (1.0 - ripple * 0.45);
        }
      }

      final angle = -math.pi / 2 + spec.normAngle * 2 * math.pi;
      final radialScale = 0.84 + 0.16 * localBloom;
      final r =
          outerRadius * spec.radiusFraction * radialScale +
          rippleBoost * 5.5 +
          (shimmer - 0.5) * 1.4;
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * r;

      final dotRadius =
          spec.dotSize *
          (0.6 + 0.4 * localBloom) *
          (isLit ? 1.14 : 1.0) *
          (1.0 + 0.10 * shimmer + 0.34 * rippleBoost);

      final double alpha;
      if (isLit) {
        alpha = (0.58 + 0.32 * shimmer + 0.10 * rippleBoost).clamp(0.0, 0.96);
      } else if (isPreview) {
        alpha = (spec.baseAlpha + 0.16 * shimmer + 0.22 * rippleBoost).clamp(
          0.0,
          0.84,
        );
      } else {
        alpha = (spec.baseAlpha * 0.68 + 0.10 * shimmer + 0.20 * rippleBoost)
            .clamp(0.0, 0.65);
      }

      final color = _toneColor(spec.toneIndex, lit: isLit || isPreview);
      canvas.drawCircle(
        pos,
        dotRadius,
        Paint()..color = color.withValues(alpha: alpha * localBloom),
      );
    }

    // 4. Luminous progress comet beacon when a fast is actively running
    if (activeBlend > 0.02) {
      final p = progress.clamp(0.0, 1.0);
      final tipAngle = -math.pi / 2 + 2 * math.pi * p;
      final tipRadius = innerRadius;
      final tip =
          center + Offset(math.cos(tipAngle), math.sin(tipAngle)) * tipRadius;
      final beaconColor = reached ? AppColors.accentWarm : AppColors.primary;
      final vis = activeBlend.clamp(0.0, 1.0);
      final breath = pulse.clamp(0.0, 1.0);

      canvas.drawCircle(
        tip,
        (7.5 + 3.5 * breath) * vis,
        Paint()
          ..color = beaconColor.withValues(alpha: (0.24 - 0.08 * breath) * vis),
      );
      canvas.drawCircle(tip, 5.2 * vis, Paint()..color = beaconColor);
      canvas.drawCircle(tip, 2.1 * vis, Paint()..color = AppColors.surface);
    }
  }

  @override
  bool shouldRepaint(_BokehConstellationPainter old) =>
      old.progress != progress ||
      old.idleFraction != idleFraction ||
      old.activeBlend != activeBlend ||
      old.pulse != pulse ||
      old.reached != reached ||
      old.bloom != bloom ||
      old.ripple != ripple ||
      old.ambientPhase != ambientPhase;
}
