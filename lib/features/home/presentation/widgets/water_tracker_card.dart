import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../shared/widgets/motion_primitives.dart';

/// Withings Health Mate iOS-styled daily hydration metric card:
/// uniform light surface (`AppColors.surface`), eyebrow icon + quick `+ 250 ml`
/// controls on top, bold primary intake figure on bottom-left, and an inline
/// 8-capsule level meter on bottom-right.
class WaterTrackerCard extends StatelessWidget {
  const WaterTrackerCard({
    super.key,
    required this.waterMl,
    required this.goalMl,
    required this.onAdd,
  });

  final int waterMl;
  final int goalMl;
  final ValueChanged<int> onAdd;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final segmentDuration = AppMotion.resolve(context, AppMotion.short);
    const totalSegments = 8;
    final stepMl = goalMl ~/ totalSegments;
    final filledSegments = (waterMl / stepMl).floor().clamp(0, totalSegments);
    final goalReached = waterMl >= goalMl;
    final pct = goalMl <= 0
        ? 0
        : ((waterMl / goalMl).clamp(0.0, 1.0) * 100).round();
    final accent = goalReached ? AppColors.accentWarm : AppColors.primary;
    final accentSoft = goalReached
        ? AppColors.accentWarmSoft
        : AppColors.primarySoft;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Withings eyebrow row: icon badge + category + quick +/- controls
            Row(
              children: [
                AnimatedContainer(
                  duration: segmentDuration,
                  curve: AppMotion.standard,
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: accentSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: accent.withValues(alpha: 0.30)),
                  ),
                  child: Icon(
                    Icons.water_drop_outlined,
                    size: 14,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Hydration',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontFamily: AppColors.fontDisplay,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                if (waterMl > 0) ...[
                  TactileScale(
                    child: SizedBox(
                      width: 30,
                      height: 30,
                      child: IconButton(
                        tooltip: 'Remove 250 ml',
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          unawaited(HapticFeedback.selectionClick());
                          onAdd(-250);
                        },
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.surfaceElevated,
                          foregroundColor: AppColors.textSecondary,
                          side: const BorderSide(color: AppColors.border),
                        ),
                        icon: const Icon(Icons.remove_rounded, size: 15),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  flex: 0,
                  child: TactileScale(
                    child: Material(
                      color: accentSoft,
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () {
                          unawaited(HapticFeedback.selectionClick());
                          onAdd(250);
                        },
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 104),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.38),
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_rounded,
                                  size: 14,
                                  color: accent,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '250 ml',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: goalReached
                                        ? AppColors.accentWarmDeep
                                        : AppColors.primaryBright,
                                    fontWeight: FontWeight.w700,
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
              ],
            ),
            const SizedBox(height: 12),
            // Primary reading + inline capsule sparkbar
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
                          '$waterMl / $goalMl ml',
                          maxLines: 1,
                          style: textTheme.titleLarge?.copyWith(
                            fontFamily: AppColors.fontDisplay,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.4,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        goalReached
                            ? 'Daily goal reached'
                            : '$pct% of daily goal',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 88,
                  height: 30,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < totalSegments; i++) ...[
                        Expanded(
                          child: AnimatedContainer(
                            duration: segmentDuration,
                            curve: AppMotion.standard,
                            height: 10.0 + i * 2.4,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: i < filledSegments
                                  ? accent
                                  : AppColors.track,
                            ),
                          ),
                        ),
                        if (i != totalSegments - 1) const SizedBox(width: 3),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
