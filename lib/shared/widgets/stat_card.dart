import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';

enum StatCardTone { forest, ochre, water, neutral }

/// Soft-tinted Withings+ Bento stat card matching HomeScreen's `WithingsFollowingRow`:
/// circular elevated icon badge with spring pop, bold Sora metric value,
/// crisp label, and optional sublabel.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.value,
    required this.label,
    this.sublabel,
    this.icon,
    this.useWarmAccent = false,
    this.tone,
    this.compact = false,
  });

  final String value;
  final String label;
  final String? sublabel;
  final IconData? icon;
  final bool useWarmAccent;
  final StatCardTone? tone;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final popDuration = AppMotion.resolve(context, AppMotion.short);
    final effectiveTone =
        tone ??
        (useWarmAccent ? StatCardTone.ochre : StatCardTone.neutral);

    final (
      Color bg,
      Color border,
      Color iconColor,
      Color labelColor,
    ) = switch (effectiveTone) {
      StatCardTone.forest => (
        AppColors.primarySoft,
        AppColors.primary.withValues(alpha: 0.22),
        AppColors.primary,
        AppColors.primaryDark,
      ),
      StatCardTone.ochre => (
        AppColors.accentWarmSoft,
        AppColors.accentWarm.withValues(alpha: 0.24),
        AppColors.accentWarm,
        AppColors.accentWarmDeep,
      ),
      StatCardTone.water => (
        AppColors.waterSoft,
        AppColors.water.withValues(alpha: 0.22),
        AppColors.water,
        AppColors.waterDeep,
      ),
      StatCardTone.neutral => (
        AppColors.surface,
        AppColors.border,
        AppColors.primary,
        AppColors.textSecondary,
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        boxShadow: effectiveTone == StatCardTone.neutral
            ? const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: EdgeInsets.all(compact ? 12 : 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              TweenAnimationBuilder<double>(
                key: ValueKey(value),
                tween: Tween<double>(
                  begin: popDuration == Duration.zero ? 1.0 : 0.85,
                  end: 1.0,
                ),
                duration: popDuration,
                curve: AppMotion.gentleSpring,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Container(
                  width: compact ? 32 : 36,
                  height: compact ? 32 : 36,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    shape: BoxShape.circle,
                    border: effectiveTone == StatCardTone.neutral
                        ? Border.all(color: AppColors.border)
                        : null,
                  ),
                  child: Icon(
                    icon,
                    size: compact ? 16 : 18,
                    color: iconColor,
                  ),
                ),
              ),
              SizedBox(height: compact ? 12 : 14),
            ],
            if (compact)
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  style: textTheme.bodySmall?.copyWith(
                    color: labelColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            else
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: labelColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style:
                    (compact ? textTheme.titleLarge : textTheme.headlineSmall)
                        ?.copyWith(
                          fontFamily: AppColors.fontDisplay,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
              ),
            ),
            if (sublabel != null) ...[
              const SizedBox(height: 2),
              Text(
                sublabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary.withValues(alpha: 0.88),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
