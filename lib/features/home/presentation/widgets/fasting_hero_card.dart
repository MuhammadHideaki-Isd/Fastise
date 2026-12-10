import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_page_route.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/confirmation_dialog.dart';
import '../../../../shared/widgets/motion_primitives.dart';
import '../../../fasting/application/fasting_controller.dart';
import '../../../fasting/application/fasting_scope.dart';
import '../../../fasting/domain/session_edit.dart';
import '../../../fasting/presentation/edit_session_screen.dart';
import '../../../fasting/presentation/session_summary_screen.dart';

/// Living Orbital Constellation + Comet Arc Hero Dial:
/// - 132 organic bokeh particles arranged across 3 harmonic parallax orbit bands
/// - Breathing dual-rim porcelain center medallion with multi-radial pastel auras
/// - Micro-chronograph hour ticks & luminous sweeping comet progress arc
/// - True 2D finger-origin bidirectional shockwave ripple & micro-sparkles on tap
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

  /// Normalized clockwise angle (`0.0 .. 1.0` from 12 o'clock) where the last
  /// touch landed on the dial, so the shockwave radiates directly from the finger.
  double _rippleOriginNorm = 0.0;

  /// Normalized unit offset (`-1..1`) of the tap inside the dial square.
  Offset _rippleOriginUnit = const Offset(0, -0.78);

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 840),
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
      _rippleOriginNorm = 0.0;
      _rippleOriginUnit = const Offset(0, -0.66);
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

  void _recordTapOrigin(Offset localPosition, double dialSize) {
    if (dialSize <= 0) return;
    final half = dialSize / 2;
    final dx = localPosition.dx - half;
    final dy = localPosition.dy - half;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist > 1.0) {
      // Clockwise angle starting at 12 o'clock (-pi/2 -> 0.0)
      final rawAngle = math.atan2(dy, dx) + math.pi / 2;
      final wrapped = rawAngle < 0 ? rawAngle + 2 * math.pi : rawAngle;
      _rippleOriginNorm = (wrapped / (2 * math.pi)).clamp(0.0, 1.0);
      final clampedScale = math.min(1.0, dist / half);
      _rippleOriginUnit = Offset(
        (dx / dist) * clampedScale,
        (dy / dist) * clampedScale,
      );
    } else {
      _rippleOriginNorm = 0.0;
      _rippleOriginUnit = Offset.zero;
    }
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
      AppPageRoute<void>(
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
    final String stateKey;
    if (session == null) {
      big = '${plan.fastingHours} h';
      inRing = 'target';
      sideTop = 'If you start now';
      caption = '${plan.eatingHours} h eating window';
      stateKey = 'idle-${plan.id}';
    } else if (reached) {
      big = _hoursMinutes(session.elapsed(now));
      inRing = 'Target reached';
      sideTop = 'Started';
      caption = '${formatClock(session.elapsed(now))} elapsed';
      stateKey = 'reached';
    } else {
      big = _hoursMinutes(session.remaining(now));
      inRing = 'left';
      sideTop = 'Started';
      caption = '${formatClock(session.elapsed(now))} elapsed';
      stateKey = 'active';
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
        // Living Orbital Constellation + Comet Arc Dial
        LayoutBuilder(
          builder: (context, box) {
            final screenH = MediaQuery.sizeOf(context).height;
            final responsiveCap = (screenH * 0.35).clamp(200.0, 258.0);
            final dialSize = math.min(responsiveCap, box.maxWidth * 0.82);

            return Center(
              child: Semantics(
                label: session == null
                    ? 'Not started'
                    : '${(progress * 100).round()}% of target',
                child: SizedBox.square(
                  dimension: dialSize,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (details) =>
                        _recordTapOrigin(details.localPosition, dialSize),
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
                                  : const Duration(milliseconds: 880),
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
                                        rippleOriginNorm: _rippleOriginNorm,
                                        rippleOriginUnit: _rippleOriginUnit,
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
                        padding: EdgeInsets.all(dialSize * 0.215),
                        child: TweenAnimationBuilder<double>(
                          key: ValueKey(stateKey),
                          tween: Tween<double>(
                            begin: reduceMotion ? 1.0 : 0.94,
                            end: 1.0,
                          ),
                          duration: shortDuration,
                          curve: AppMotion.gentleSpring,
                          builder: (context, scale, child) =>
                              Transform.scale(scale: scale, child: child),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  big,
                                  maxLines: 1,
                                  style: theme.textTheme.displayMedium
                                      ?.copyWith(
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
                      _rippleOriginNorm = 0.0;
                      _rippleOriginUnit = const Offset(0, -0.66);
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
                            AppPageRoute<void>(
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
    required this.bandIndex,
    required this.radiusFraction,
    required this.dotSize,
    required this.toneIndex,
    required this.phase,
    required this.baseAlpha,
  });

  /// Base clockwise normalized angle from 12 o'clock (`0.0 .. 1.0`).
  final double normAngle;

  /// Orbit band (`0`: inner, `1`: mid, `2`: outer) for 3-layer parallax.
  final int bandIndex;

  /// Fraction of outer dial radius (`0.73 .. 0.96`).
  final double radiusFraction;

  /// Base dot radius in logical pixels.
  final double dotSize;

  /// Palette tone index (`0..3`), mapped strictly to [AppColors].
  final int toneIndex;

  /// Phase offset (`0 .. 2*pi`) for organic breathing & shimmer.
  final double phase;

  /// Base resting alpha (`0.26 .. 0.66`).
  final double baseAlpha;
}

/// Generates 132 organic 3-band parallax bokeh particles once at startup.
final List<_BokehSpec> _bokehSpecs = () {
  final rng = math.Random(4207);
  final list = <_BokehSpec>[];
  const count = 132;
  const bands = [0.762, 0.850, 0.934];

  for (var i = 0; i < count; i++) {
    final bandIdx = i % 3;
    final band = bands[bandIdx];
    final baseNorm = (i / count + (rng.nextDouble() - 0.5) * 0.015) % 1.0;
    final norm = baseNorm < 0 ? baseNorm + 1.0 : baseNorm;
    final rFrac = band + (rng.nextDouble() - 0.5) * 0.056;
    final size = 2.4 + math.pow(rng.nextDouble(), 1.28) * 4.1;
    final tone = (i + rng.nextInt(3)) % 4;
    final phase = rng.nextDouble() * 2 * math.pi;
    final alpha = 0.26 + rng.nextDouble() * 0.38;
    list.add(
      _BokehSpec(
        normAngle: norm,
        bandIndex: bandIdx,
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
    required this.rippleOriginNorm,
    required this.rippleOriginUnit,
    required this.ambientPhase,
  });

  final double progress;
  final double idleFraction;
  final double activeBlend;
  final double pulse;
  final bool reached;
  final double bloom;
  final double ripple;
  final double rippleOriginNorm;
  final Offset rippleOriginUnit;
  final double ambientPhase;

  Color _toneColor(int toneIndex, {required double litAmount}) {
    final warmTint = Color.alphaBlend(
      AppColors.water.withValues(alpha: 0.40),
      AppColors.waterSoft,
    );
    if (reached && litAmount > 0.35) {
      return switch (toneIndex) {
        0 => AppColors.accentWarm,
        1 => AppColors.primary,
        2 => warmTint,
        _ => AppColors.accentWarmDeep,
      };
    }
    return switch (toneIndex) {
      0 => AppColors.primary,
      1 => AppColors.accentWarm,
      2 => warmTint,
      _ => Color.lerp(
        AppColors.borderHighlight,
        AppColors.primaryDark,
        litAmount.clamp(0.0, 1.0),
      )!,
    };
  }

  /// Softly feathered `0.0 .. 1.0` illumination across the sweep boundary so
  /// orbiting particles ignite smoothly instead of popping abruptly.
  double _smoothArcFactor(double normAngle, double sweep) {
    if (sweep <= 0.001) return 0.0;
    if (sweep >= 0.995) return 1.0;
    const feather = 0.032;
    if (normAngle <= sweep - feather) return 1.0;
    if (normAngle >= sweep + feather) return 0.0;
    final t = 1.0 - ((normAngle - (sweep - feather)) / (2 * feather));
    return (t * t * (3 - 2 * t)).clamp(0.0, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outerRadius = size.shortestSide / 2;
    final innerRadius = outerRadius * 0.642;
    final theta = ambientPhase * 2 * math.pi;
    final breathWave = 0.5 + 0.5 * math.sin(theta);

    // 1. Soft outer atmospheric glow behind the center porcelain medallion
    canvas.drawCircle(
      center,
      innerRadius * (1.03 + 0.025 * breathWave),
      Paint()
        ..shader = RadialGradient(
          colors: [
            (reached ? AppColors.accentWarm : AppColors.primary).withValues(
              alpha: 0.14 + 0.05 * breathWave,
            ),
            AppColors.background.withValues(alpha: 0.0),
          ],
          stops: const [0.72, 1.0],
        ).createShader(
          Rect.fromCircle(center: center, radius: innerRadius * 1.08),
        ),
    );

    // 2. Breathing Porcelain Center Medallion + Tri-Radial Orbiting Pastel Auras
    canvas.drawCircle(
      center,
      innerRadius,
      Paint()..color = AppColors.surfaceElevated.withValues(alpha: 0.92),
    );

    final auraOffsetA =
        center +
        Offset(
              math.cos(theta - math.pi * 0.72),
              math.sin(theta - math.pi * 0.72),
            ) *
            (innerRadius * 0.30);
    final auraOffsetB =
        center +
        Offset(
              math.cos(theta + math.pi * 0.25),
              math.sin(theta + math.pi * 0.25),
            ) *
            (innerRadius * 0.32);
    final auraOffsetC =
        center +
        Offset(
              math.cos(-theta + math.pi * 0.85),
              math.sin(-theta + math.pi * 0.85),
            ) *
            (innerRadius * 0.26);

    final auraRadiusA = innerRadius * (0.86 + 0.06 * math.sin(theta));
    final auraRadiusB = innerRadius * (0.88 + 0.06 * math.cos(theta));
    canvas.drawCircle(
      auraOffsetA,
      auraRadiusA,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.accentWarm.withValues(alpha: 0.18),
            AppColors.accentWarmSoft.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: auraOffsetA, radius: auraRadiusA)),
    );
    canvas.drawCircle(
      auraOffsetB,
      auraRadiusB,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.20),
            AppColors.primarySoft.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: auraOffsetB, radius: auraRadiusB)),
    );
    canvas.drawCircle(
      auraOffsetC,
      innerRadius * 0.72,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.water.withValues(alpha: 0.10),
            AppColors.waterSoft.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: auraOffsetC, radius: innerRadius * 0.72),
        ),
    );

    // Dual-rim specular catchlight border framing the center readout
    canvas.drawCircle(
      center,
      innerRadius - 1.2,
      Paint()
        ..color = AppColors.surfaceElevated
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      center,
      innerRadius,
      Paint()
        ..color = AppColors.borderHighlight.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // 3. Delicate 12-Hour Micro-Chronograph Ticks hugging the medallion rim
    final activeSweep = activeBlend > 0.02
        ? progress.clamp(0.0, 1.0)
        : idleFraction;
    for (var h = 0; h < 12; h++) {
      final tickNorm = h / 12.0;
      final tickAngle = -math.pi / 2 + tickNorm * 2 * math.pi;
      final isMajor = h % 3 == 0;
      final tickLit = tickNorm <= activeSweep + 0.005;
      final innerTick = innerRadius + 3.4;
      final outerTick = innerRadius + (isMajor ? 7.0 : 5.4);
      final dir = Offset(math.cos(tickAngle), math.sin(tickAngle));
      canvas.drawLine(
        center + dir * innerTick,
        center + dir * outerTick,
        Paint()
          ..color = (tickLit
                  ? (reached ? AppColors.accentWarm : AppColors.primary)
                  : AppColors.borderHighlight)
              .withValues(alpha: tickLit ? (isMajor ? 0.62 : 0.40) : 0.42)
          ..strokeWidth = isMajor ? 1.5 : 1.1
          ..strokeCap = StrokeCap.round,
      );
    }

    // 4. 2D Expanding Touch Shockwave Halo from the exact finger tap point
    final rippleActive = ripple > 0.001 && ripple < 0.999;
    if (rippleActive) {
      final rippleEase = Curves.easeOutCubic.transform(ripple);
      final origin = center + rippleOriginUnit * outerRadius;
      final waveRadius = outerRadius * (0.12 + 0.95 * rippleEase);
      final waveAlpha = (0.28 * (1.0 - rippleEase)).clamp(0.0, 1.0);
      canvas.save();
      final ringPath = Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(Rect.fromCircle(center: center, radius: outerRadius * 1.02))
        ..addOval(Rect.fromCircle(center: center, radius: innerRadius * 0.92));
      canvas.clipPath(ringPath);
      canvas.drawCircle(
        origin,
        waveRadius,
        Paint()
          ..color = (reached ? AppColors.accentWarm : AppColors.primary)
              .withValues(alpha: waveAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * (1.0 - 0.45 * rippleEase),
      );
      canvas.restore();
    }

    // 5. 132 3-Band Parallax Orbital Bokeh Constellation Particles
    for (final spec in _bokehSpecs) {
      // Angular staggered bloom on initial mount
      final localBloom =
          ((bloom - spec.normAngle * 0.22) / 0.78).clamp(0.0, 1.0);
      if (localBloom <= 0.01) continue;

      // Seamless integer-harmonic 3-layer parallax orbital drift
      // (ambientPhase = 0.0 and 1.0 yield identical modulo positions)
      final double angularDrift = switch (spec.bandIndex) {
        0 => ambientPhase + 0.007 * (math.sin(theta * 2 + spec.phase) - math.sin(spec.phase)),
        1 => 0.020 * (math.sin(theta + spec.phase) - math.sin(spec.phase)),
        _ => ambientPhase + 0.012 * (math.cos(theta * 2 + spec.phase) - math.cos(spec.phase)),
      };
      final rawNorm = (spec.normAngle + angularDrift) % 1.0;
      final currentNorm = rawNorm < 0 ? rawNorm + 1.0 : rawNorm;

      final litFactor = activeBlend > 0.02
          ? _smoothArcFactor(currentNorm, progress.clamp(0.0, 1.0))
          : 0.0;
      final previewFactor = activeBlend <= 0.02
          ? _smoothArcFactor(currentNorm, idleFraction)
          : 0.0;

      // Travelling organic shimmer & radial breathing wave
      final shimmer = 0.5 + 0.5 * math.sin(theta * 2 + spec.phase);
      final travellingSheen =
          0.5 + 0.5 * math.cos((currentNorm - ambientPhase) * 2 * math.pi);
      final radialWave =
          math.sin(theta * 2 - currentNorm * 4 * math.pi + spec.phase * 0.5) *
          2.3;

      // Bidirectional finger-origin shockwave sweeping out from rippleOriginNorm
      var rippleBoost = 0.0;
      if (rippleActive) {
        final rawDist = (currentNorm - rippleOriginNorm).abs();
        final angularDist = math.min(rawDist, 1.0 - rawDist); // 0.0 .. 0.5
        final waveFront = ripple * 0.56;
        final distFromFront = (angularDist - waveFront).abs();
        if (distFromFront < 0.115) {
          rippleBoost =
              math.cos((distFromFront / 0.115) * (math.pi / 2)) *
              (1.0 - ripple * 0.35);
        }
      }

      final angle = -math.pi / 2 + currentNorm * 2 * math.pi;
      final radialScale = 0.84 + 0.16 * localBloom;
      final r =
          outerRadius * spec.radiusFraction * radialScale +
          radialWave +
          (shimmer - 0.5) * 1.6 +
          rippleBoost * 6.4;
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * r;

      final dotRadius =
          spec.dotSize *
          (0.62 + 0.38 * localBloom) *
          (1.0 + 0.18 * litFactor + 0.06 * previewFactor * travellingSheen) *
          (1.0 + 0.12 * shimmer + 0.42 * rippleBoost);

      final double alpha;
      if (activeBlend > 0.02) {
        final litAlpha = 0.62 + 0.30 * shimmer + 0.10 * travellingSheen;
        final unlitAlpha = spec.baseAlpha * 0.64 + 0.10 * shimmer;
        alpha =
            (unlitAlpha + (litAlpha - unlitAlpha) * litFactor + 0.24 * rippleBoost)
                .clamp(0.0, 0.97);
      } else {
        final prevAlpha =
            spec.baseAlpha + 0.18 * shimmer + 0.14 * travellingSheen;
        final restAlpha = spec.baseAlpha * 0.70 + 0.10 * shimmer;
        alpha =
            (restAlpha +
                    (prevAlpha - restAlpha) * previewFactor +
                    0.26 * rippleBoost)
                .clamp(0.0, 0.92);
      }

      final baseColor = _toneColor(
        spec.toneIndex,
        litAmount: math.max(litFactor, previewFactor * 0.85),
      );
      final color = rippleBoost > 0.05
          ? Color.lerp(
              baseColor,
              AppColors.accentWarm,
              (rippleBoost * 0.45).clamp(0.0, 0.45),
            )!
          : baseColor;

      // Soft outer halo on prominent lit or rippled bokeh particles
      if ((litFactor > 0.6 && spec.dotSize > 4.6) || rippleBoost > 0.25) {
        canvas.drawCircle(
          pos,
          dotRadius * 1.65,
          Paint()
            ..color = color.withValues(
              alpha: (0.14 * litFactor + 0.18 * rippleBoost) * localBloom,
            ),
        );
      }

      canvas.drawCircle(
        pos,
        dotRadius,
        Paint()..color = color.withValues(alpha: alpha * localBloom),
      );
    }

    // 6. Luminous Inner Progress / Preview Arc + Glowing Comet Beacon & Sparks
    final arcRect = Rect.fromCircle(center: center, radius: innerRadius);
    if (activeBlend <= 0.02) {
      // Idle preview sheen arc around the medallion rim
      final previewSweep = 2 * math.pi * idleFraction * bloom;
      if (previewSweep > 0.02) {
        canvas.drawArc(
          arcRect,
          -math.pi / 2,
          previewSweep,
          false,
          Paint()
            ..shader = SweepGradient(
              colors: [
                AppColors.primary.withValues(alpha: 0.20),
                AppColors.primary.withValues(alpha: 0.48),
                AppColors.accentWarm.withValues(alpha: 0.44),
                AppColors.primary.withValues(alpha: 0.20),
              ],
              stops: const [0.0, 0.52, 0.88, 1.0],
              transform: GradientRotation(-math.pi / 2 + theta * 0.25),
            ).createShader(arcRect)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round,
        );

        // Orbiting idle pearl travelling gently along the preview arc
        final pearlNorm = (ambientPhase * idleFraction) % idleFraction;
        final pearlAngle = -math.pi / 2 + pearlNorm * 2 * math.pi;
        final pearlPos =
            center +
            Offset(math.cos(pearlAngle), math.sin(pearlAngle)) * innerRadius;
        canvas.drawCircle(
          pearlPos,
          5.2 * bloom,
          Paint()..color = AppColors.primary.withValues(alpha: 0.18 * bloom),
        );
        canvas.drawCircle(
          pearlPos,
          2.6 * bloom,
          Paint()..color = AppColors.primary.withValues(alpha: 0.72 * bloom),
        );
      }
    } else {
      // Active glowing comet arc
      final p = progress.clamp(0.0, 1.0);
      final vis = activeBlend.clamp(0.0, 1.0);
      final sweepAngle = math.max(0.03, 2 * math.pi * p);
      final endColor = reached ? AppColors.accentWarm : AppColors.primaryBright;
      final midColor = reached ? AppColors.accentWarmDeep : AppColors.primary;

      // Soft outer bloom along the active arc
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        sweepAngle,
        false,
        Paint()
          ..color = endColor.withValues(alpha: 0.24 * vis)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.2
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
      );

      // Crisp gradient comet stroke
      canvas.drawArc(
        arcRect,
        -math.pi / 2,
        sweepAngle,
        false,
        Paint()
          ..shader = SweepGradient(
            colors: [
              AppColors.primaryDark.withValues(alpha: 0.55),
              midColor,
              endColor,
              AppColors.primaryDark.withValues(alpha: 0.55),
            ],
            stops: const [0.0, 0.55, 0.97, 1.0],
            transform: const GradientRotation(-math.pi / 2),
          ).createShader(arcRect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round,
      );

      // Pulsing Comet Head Jewel + 3 Orbiting Micro-Spark Satellites
      final tipAngle = -math.pi / 2 + 2 * math.pi * p;
      final tip =
          center + Offset(math.cos(tipAngle), math.sin(tipAngle)) * innerRadius;
      final beaconColor = reached ? AppColors.accentWarm : AppColors.primary;
      final breath = pulse.clamp(0.0, 1.0);

      // Trailing micro-sparks behind the comet head
      for (var s = 0; s < 3; s++) {
        final trailAngle = tipAngle - (0.065 + s * 0.052);
        final wobble = math.sin(theta * 3 + s * 2.1) * 3.2;
        final sparkPos =
            center +
            Offset(math.cos(trailAngle), math.sin(trailAngle)) *
                (innerRadius + wobble);
        canvas.drawCircle(
          sparkPos,
          (2.3 - s * 0.45) * vis,
          Paint()
            ..color = beaconColor.withValues(alpha: (0.62 - s * 0.16) * vis),
        );
      }

      canvas.drawCircle(
        tip,
        (9.5 + 3.8 * breath) * vis,
        Paint()
          ..color = beaconColor.withValues(alpha: (0.24 - 0.08 * breath) * vis),
      );
      canvas.drawCircle(tip, 5.6 * vis, Paint()..color = beaconColor);
      canvas.drawCircle(tip, 2.3 * vis, Paint()..color = AppColors.surface);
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
      old.rippleOriginNorm != rippleOriginNorm ||
      old.rippleOriginUnit != rippleOriginUnit ||
      old.ambientPhase != ambientPhase;
}
