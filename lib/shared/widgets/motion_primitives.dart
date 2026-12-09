import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';

/// Soft physical press compression that does not compete in the gesture arena
/// with inner [InkWell], [FilledButton], or [OutlinedButton] widgets.
class TactileScale extends StatefulWidget {
  const TactileScale({
    super.key,
    required this.child,
    this.pressedScale = 0.95,
    this.enabled = true,
  });

  final Widget child;
  final double pressedScale;
  final bool enabled;

  @override
  State<TactileScale> createState() => _TactileScaleState();
}

class _TactileScaleState extends State<TactileScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || AppMotion.reduceMotion(context)) {
      return widget.child;
    }
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: AppMotion.micro,
        curve: _pressed ? AppMotion.standard : AppMotion.gentleSpring,
        child: widget.child,
      ),
    );
  }
}

/// Calm fade + slight upward glide on mount (and optionally when [resetKey]
/// changes). Driven by a single [AnimationController] with [Interval] rather
/// than delayed timers so widget disposal is always deterministic.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.maxStaggerIndex = 5,
    this.resetKey,
    this.offset = const Offset(0, 8),
    this.duration = const Duration(milliseconds: 420),
  });

  final Widget child;
  final int index;
  final int maxStaggerIndex;
  final Object? resetKey;
  final Offset offset;
  final Duration duration;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduceMotion(context)) {
      _controller.value = 1.0;
      _started = true;
    } else if (!_started) {
      _started = true;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant StaggeredEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.resetKey != widget.resetKey) {
      if (AppMotion.reduceMotion(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduceMotion(context) || widget.index > widget.maxStaggerIndex) {
      return widget.child;
    }

    final step = widget.index.clamp(0, widget.maxStaggerIndex);
    final start = (step * 0.08).clamp(0.0, 0.45);

    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final raw = _controller.value;
        final t = raw <= start
            ? 0.0
            : AppMotion.standard.transform(
                ((raw - start) / (1.0 - start)).clamp(0.0, 1.0),
              );
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(
              widget.offset.dx * (1.0 - t),
              widget.offset.dy * (1.0 - t),
            ),
            child: child,
          ),
        );
      },
    );
  }
}

/// Smoothly animates the horizontal split between fasting hours (forest green)
/// and eating window hours (ochre) when plans or custom hours change.
class AnimatedSplitBar extends StatelessWidget {
  const AnimatedSplitBar({
    super.key,
    required this.primaryFlex,
    required this.secondaryFlex,
    this.height = 6,
    this.gap = 4,
    this.primaryColor = AppColors.primary,
    this.secondaryColor = AppColors.accentWarm,
  });

  final int primaryFlex;
  final int secondaryFlex;
  final double height;
  final double gap;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  Widget build(BuildContext context) {
    final total = primaryFlex + secondaryFlex;
    final targetRatio = total <= 0
        ? 0.5
        : (primaryFlex / total).clamp(0.0, 1.0);
    final duration = AppMotion.resolve(context, AppMotion.medium);

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: height,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: targetRatio),
          duration: duration,
          curve: AppMotion.standard,
          builder: (context, ratio, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final effectiveGap = math.min(gap, constraints.maxWidth * 0.2);
                final available = math.max(
                  0.0,
                  constraints.maxWidth - effectiveGap,
                );
                final leftWidth = available * ratio.clamp(0.0, 1.0);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: leftWidth,
                      child: ColoredBox(color: primaryColor),
                    ),
                    SizedBox(width: effectiveGap),
                    Expanded(child: ColoredBox(color: secondaryColor)),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
