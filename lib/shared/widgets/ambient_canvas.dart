import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Ultra-lightweight atmospheric aurora backdrop using opaque color-blended
/// radial washes (zero `BackdropFilter` or `saveLayer` blur cost).
class AmbientBackdrop extends StatelessWidget {
  const AmbientBackdrop({
    super.key,
    required this.child,
    this.warmSecondary = true,
  });

  final Widget child;
  final bool warmSecondary;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.65, -1.05),
                radius: 1.15,
                colors: [
                  AppColors.surfaceTint(
                    AppColors.primary,
                    0.11,
                    AppColors.background,
                  ),
                  AppColors.background,
                ],
              ),
            ),
          ),
        ),
        if (warmSecondary)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.95, -0.55),
                  radius: 0.90,
                  colors: [
                    AppColors.accentWarm.withValues(alpha: 0.05),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}

/// Top-lit beveled dark card with a 1px specular catchlight along the upper
/// rim — delivering luxury obsidian-glass depth without runtime blur filters.
class BeveledCard extends StatelessWidget {
  const BeveledCard({
    super.key,
    required this.child,
    this.accent = AppColors.primary,
    this.accentStrength = 0.14,
    this.radius = 24,
    this.padding,
    this.elevated = false,
    this.highlightBorder = false,
  });

  final Widget child;
  final Color accent;
  final double accentStrength;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final bool elevated;
  final bool highlightBorder;

  @override
  Widget build(BuildContext context) {
    final base = elevated ? AppColors.surfaceElevated : AppColors.surface;
    final rimTop = highlightBorder
        ? accent.withValues(alpha: 0.52)
        : Color.alphaBlend(
            Colors.white.withValues(alpha: 0.10),
            AppColors.borderHighlight,
          );
    final rimBottom = highlightBorder
        ? accent.withValues(alpha: 0.20)
        : AppColors.border;

    Widget content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [rimTop, rimBottom],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(1),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius - 1),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: const Alignment(0.85, 1.0),
              stops: const [0.0, 0.46, 1.0],
              colors: [
                AppColors.surfaceTint(accent, accentStrength, base),
                AppColors.surfaceTint(accent, accentStrength * 0.26, base),
                base,
              ],
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius - 1),
            child: content,
          ),
        ),
      ),
    );
  }
}
