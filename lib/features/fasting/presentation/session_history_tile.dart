import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/editorial_surfaces.dart';
import '../domain/fasting_session.dart';
import 'session_details.dart';

/// One completed session styled in the Withings+ Timeline Card aesthetic.
/// Tapping opens its details sheet.
class SessionHistoryTile extends StatelessWidget {
  const SessionHistoryTile({
    super.key,
    required this.session,
    this.showDate = false,
  });

  final FastingSession session;

  /// Include the date in the subtitle (used where no date header exists).
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final start = session.startAt;
    final end = session.endAt ?? start;
    final actual = session.actualDuration;
    final plannedSeconds = session.plannedDuration.inSeconds;
    final ratio = plannedSeconds <= 0
        ? 0.0
        : (actual.inSeconds / plannedSeconds).clamp(0.0, 1.0);
    final metTarget = plannedSeconds > 0 && actual.inSeconds >= plannedSeconds;
    final pct = (ratio * 100).round();

    final range = '${formatTime(start)} → ${formatTime(end)}';
    final subtitle = [if (showDate) formatDate(start), range].join(' · ');
    final reduceMotion = AppMotion.reduceMotion(context);

    return EditorialCard(
      onTap: () => showSessionDetailSheet(context, session),
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: metTarget ? AppColors.primary : AppColors.primarySoft,
              shape: BoxShape.circle,
              border: metTarget
                  ? null
                  : Border.all(
                      color: AppColors.primary.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
            ),
            child: Icon(
              metTarget ? Icons.check_rounded : Icons.timelapse_rounded,
              size: 17,
              color: metTarget ? AppColors.onPrimary : AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      formatDuration(actual),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontFamily: AppColors.fontDisplay,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.5,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: metTarget
                            ? AppColors.primarySoft
                            : AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: metTarget
                              ? AppColors.primary.withValues(alpha: 0.30)
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        session.planNameSnapshot,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.primaryBright,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (session.edited)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentWarmSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'edited',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.accentWarmDeep,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            begin: reduceMotion ? ratio : 0.0,
                            end: ratio,
                          ),
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 440),
                          curve: AppMotion.standard,
                          builder: (context, animatedRatio, _) {
                            return LinearProgressIndicator(
                              value: animatedRatio,
                              minHeight: 5,
                              backgroundColor: AppColors.track,
                              color: metTarget
                                  ? AppColors.primary
                                  : AppColors.accentWarm,
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$pct%',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: metTarget
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
            size: 20,
          ),
        ],
      ),
    );
  }
}
