import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'ambient_canvas.dart';

/// Bento stat card with top-lit obsidian bevel, circular glowing icon badge,
/// crisp tabular Sora numerals, and subtle micro-accent bar.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.value,
    required this.label,
    this.sublabel,
    this.icon,
    this.useWarmAccent = false,
    this.compact = false,
  });

  final String value;
  final String label;
  final String? sublabel;
  final IconData? icon;
  final bool useWarmAccent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = useWarmAccent ? AppColors.accentWarm : AppColors.primary;
    final accentSoft = useWarmAccent
        ? AppColors.accentWarmSoft
        : AppColors.primarySoft;

    return BeveledCard(
      accent: accent,
      accentStrength: 0.19,
      radius: 21,
      padding: EdgeInsets.all(compact ? 12 : 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Row(
              children: [
                Container(
                  width: compact ? 30 : 34,
                  height: compact ? 30 : 34,
                  decoration: BoxDecoration(
                    color: accentSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: accent.withValues(alpha: 0.36)),
                  ),
                  child: Icon(icon, size: compact ? 15 : 17, color: accent),
                ),
                const Spacer(),
                Container(
                  width: compact ? 12 : 16,
                  height: 3,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? 10 : 12),
          ],
          if (compact)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                maxLines: 1,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            )
          else
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: (compact ? textTheme.titleLarge : textTheme.headlineSmall)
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
                color: AppColors.textSecondary.withValues(alpha: 0.82),
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
