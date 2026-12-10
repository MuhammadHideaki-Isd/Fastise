import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/motion_primitives.dart';
import '../../../fasting/application/fasting_scope.dart';
import '../../../ramadan/application/ramadan_service.dart';

/// Home in Ramadan mode: today's imsak and maghrib for the chosen city, and
/// the estimated Hijri date, styled as a Withings focus companion card.
class RamadanCard extends StatelessWidget {
  const RamadanCard({super.key});

  @override
  Widget build(BuildContext context) {
    final service = RamadanScope.maybeOf(context);
    final city = service?.city;
    final visible =
        service != null && city != null && service.settings.ramadanMode;
    final duration = AppMotion.resolve(context, AppMotion.medium);

    if (!visible) {
      return AnimatedSize(
        duration: duration,
        curve: AppMotion.standard,
        alignment: Alignment.topCenter,
        child: const SizedBox(width: double.infinity),
      );
    }

    final theme = Theme.of(context);
    final now = FastingScope.of(context).now();
    final t = service.timesFor(now)!;

    Widget timeSlot(String label, DateTime at, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatTime(at),
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: AppColors.fontDisplay,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );

    return AnimatedSize(
      duration: duration,
      curve: AppMotion.standard,
      alignment: Alignment.topCenter,
      child: StaggeredEntrance(
        offset: const Offset(0, 6),
        duration: AppMotion.medium,
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.30),
                          ),
                        ),
                        child: const Icon(
                          Icons.nights_stay_outlined,
                          size: 14,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Ramadan · ${city.name} · ≈ ${service.hijriToday().label}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  IntrinsicHeight(
                    child: Row(
                      children: [
                        // Green = fasting starts, ochre = eating window opens.
                        timeSlot('Imsak', t.imsak, AppColors.primary),
                        const VerticalDivider(width: 24),
                        timeSlot('Maghrib', t.maghrib, AppColors.accentWarmDeep),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
