import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// Display-only timer readout. The caller supplies already-computed values;
/// the timestamp-based calculation lives in the session model.
class FastingTimer extends StatelessWidget {
  const FastingTimer({
    super.key,
    required this.statusLabel,
    required this.timeText,
    required this.caption,
    this.active = false,
  });

  final String statusLabel;
  final String timeText;
  final String caption;

  /// Fills the status dot (the label itself always says what is going on).
  final bool active;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      label: '$statusLabel, $timeText, $caption',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? AppColors.primary : Colors.transparent,
                  border: Border.all(
                    color: active ? AppColors.primary : AppColors.textSecondary,
                    width: 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  statusLabel,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              timeText,
              style: textTheme.displayLarge?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                height: 1.05,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
