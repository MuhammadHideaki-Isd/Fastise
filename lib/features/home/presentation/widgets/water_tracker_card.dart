import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/ambient_canvas.dart';

/// Sleek daily hydration Bento strip with 8 luminous capsule segments
/// (250 ml each -> 2000 ml daily target) that resets automatically each day.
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
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    const totalSegments = 8;
    final stepMl = goalMl ~/ totalSegments;
    final filledSegments = (waterMl / stepMl).floor().clamp(0, totalSegments);
    final goalReached = waterMl >= goalMl;
    final accent = goalReached ? AppColors.accentWarm : AppColors.primary;

    return BeveledCard(
      accent: accent,
      accentStrength: 0.14,
      radius: 22,
      padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: goalReached
                      ? AppColors.accentWarmSoft
                      : AppColors.primarySoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.34)),
                ),
                child: Icon(
                  Icons.water_drop_outlined,
                  size: 15,
                  color: accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hydration',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontFamily: AppColors.fontDisplay,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$waterMl / $goalMl ml',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              if (waterMl > 0) ...[
                SizedBox(
                  width: 34,
                  height: 34,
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
                    icon: const Icon(Icons.remove_rounded, size: 16),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Material(
                color: goalReached
                    ? AppColors.accentWarmSoft
                    : AppColors.primarySoft,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    onAdd(250);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.40),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 15, color: accent),
                        const SizedBox(width: 3),
                        Text(
                          '250 ml',
                          style: textTheme.labelSmall?.copyWith(
                            color: goalReached
                                ? AppColors.accentWarm
                                : AppColors.primaryBright,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              for (var i = 0; i < totalSegments; i++) ...[
                Expanded(
                  child: AnimatedContainer(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    height: 5.5,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      color: i < filledSegments
                          ? accent
                          : AppColors.border.withValues(alpha: 0.8),
                    ),
                  ),
                ),
                if (i != totalSegments - 1) const SizedBox(width: 5),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
