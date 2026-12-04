import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/utils/formatters.dart';
import '../../../fasting/application/fasting_scope.dart';
import '../../../ramadan/application/ramadan_service.dart';

/// Home in Ramadan mode: today's imsak and maghrib for the chosen city, and
/// the estimated Hijri date. Hidden outside Ramadan mode.
class RamadanCard extends StatelessWidget {
  const RamadanCard({super.key});

  @override
  Widget build(BuildContext context) {
    final service = RamadanScope.maybeOf(context);
    final city = service?.city;
    if (service == null || city == null || !service.settings.ramadanMode) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final now = FastingScope.of(context).now();
    final t = service.timesFor(now)!;

    Widget time(String label, DateTime at, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: color)),
          const SizedBox(height: 2),
          Text(
            formatTime(at),
            style: theme.textTheme.titleLarge?.copyWith(
              fontFamily: AppColors.fontDisplay,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ramadan · ${city.name} · ≈ ${service.hijriToday().label}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  // Green = fasting starts, ochre = eating window opens.
                  time('Imsak', t.imsak, AppColors.primary),
                  time('Maghrib', t.maghrib, AppColors.accentWarm),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
