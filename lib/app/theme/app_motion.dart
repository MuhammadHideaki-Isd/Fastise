import 'package:flutter/widgets.dart';

/// Calm & Tactile motion tokens aligned with the Bone & Forest design language.
///
/// Every discrete transition is bounded, and continuous ambient loops (such as
/// the bokeh constellation shimmer) are gated by [AmbientMotionScope] and
/// automatically paused when reduced motion is enabled or a tab is offscreen.
abstract final class AppMotion {
  /// Quick physical press/release acknowledgement.
  static const Duration micro = Duration(milliseconds: 150);

  /// Subtle state transitions: tab glides, day pills, selection chips.
  static const Duration short = Duration(milliseconds: 220);

  /// Structural transitions: dialogs, card size morphs, split-bar proportions.
  static const Duration medium = Duration(milliseconds: 320);

  /// Choreographed moments: hero ring sweep, summary bloom, chart cascade.
  static const Duration long = Duration(milliseconds: 580);

  /// Slow continuous ambient orbit period for living hero visuals.
  static const Duration ambientOrbit = Duration(seconds: 22);

  /// Calm deceleration for position, size, opacity, and color transitions.
  static const Curve standard = Curves.easeOutCubic;

  /// Tactile spring with a soft ~3% overshoot for scale and rotation only.
  /// Do not pass unclamped values from this curve into [Opacity].
  static const Curve gentleSpring = Cubic(0.22, 1.18, 0.36, 1.0);

  /// Clean exit acceleration when dismissing overlays.
  static const Curve exit = Curves.easeInCubic;

  /// True when the user has requested reduced motion at the system level.
  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// True when continuous ambient shimmer/orbit animations are enabled.
  static bool liveLoopEnabled(BuildContext context) {
    if (reduceMotion(context)) return false;
    return AmbientMotionScope.isEnabled(context);
  }

  /// Returns [Duration.zero] when reduced motion is enabled.
  static Duration resolve(BuildContext context, Duration normal) =>
      reduceMotion(context) ? Duration.zero : normal;
}

/// Controls whether continuous ambient background loops run. Enabled in
/// production (`main.dart`) and left off by default in `pumpAndSettle` tests.
class AmbientMotionScope extends InheritedWidget {
  const AmbientMotionScope({
    super.key,
    required this.enabled,
    required super.child,
  });

  final bool enabled;

  static bool isEnabled(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AmbientMotionScope>()?.enabled ??
      false;

  @override
  bool updateShouldNotify(AmbientMotionScope oldWidget) =>
      oldWidget.enabled != enabled;
}
