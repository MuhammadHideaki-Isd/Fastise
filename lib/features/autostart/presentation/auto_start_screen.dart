import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/ambient_canvas.dart';
import '../../../shared/widgets/editorial_surfaces.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../../fasting/application/fasting_scope.dart';
import '../../notifications/application/reminder_service.dart';
import '../../notifications/presentation/notification_settings_screen.dart';
import '../application/auto_start_service.dart';
import '../domain/auto_start.dart';

const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _formatMinute(int m) =>
    '${(m ~/ 60).toString().padLeft(2, '0')}:'
    '${(m % 60).toString().padLeft(2, '0')}';

/// One-line state for the Profile row.
String autoStartSummary(AutoStartSchedule s) {
  if (!s.enabled) return 'Off';
  final days = s.weekdays.length == 7
      ? 'Every day'
      : [
          for (var d = 1; d <= 7; d++)
            if (s.weekdays.contains(d)) _dayLabels[d - 1],
        ].join(', ');
  return '$days · ${_formatMinute(s.minuteOfDay)}';
}

/// Schedule that starts fasts on its own, styled in Withings+ Editorial Bone & Forest.
class AutoStartScreen extends StatelessWidget {
  const AutoStartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = AutoStartScope.maybeOf(context);
    if (service == null) return const SizedBox.shrink();
    final reminders = ReminderScope.maybeOf(context);
    final plan = FastingScope.of(context).selectedPlan;
    final s = service.schedule;
    final notificationsOk = reminders?.permissions.notifications ?? true;
    final next = s.enabled ? service.nextSlotIgnoringSkips() : null;
    final nextSkipped = next != null && s.skippedDays.contains(dayKey(next));

    Future<void> pickTime() async {
      final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(
          hour: s.minuteOfDay ~/ 60,
          minute: s.minuteOfDay % 60,
        ),
      );
      if (t != null) {
        await service.updateSchedule(
          s.copyWith(minuteOfDay: t.hour * 60 + t.minute),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Auto-start'),
      ),
      body: AmbientBackdrop(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Text(
                    'Start fasts on a schedule',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontFamily: AppColors.fontDisplay,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'At the set time a ${plan.name} fast starts without '
                    'opening Fastise, and you get a notification with Cancel. '
                    'A cancelled fast is not saved. If the real start was '
                    'different, fix it with Edit start.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.48,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (!notificationsOk && reminders != null) ...[
                    NotificationsOffCard(service: reminders),
                    const SizedBox(height: 14),
                  ],
                  StaggeredEntrance(
                    child: EditorialCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            secondary: const EditorialIconBadge(
                              icon: Icons.event_repeat_rounded,
                              size: 36,
                              iconSize: 18,
                            ),
                            value: s.enabled,
                            onChanged: notificationsOk || s.enabled
                                ? (v) => service.updateSchedule(
                                    s.copyWith(enabled: v),
                                  )
                                : null,
                            title: Text(
                              'Auto-start',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontFamily: AppColors.fontDisplay,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              notificationsOk
                                  ? 'Sends a notification with Cancel each time'
                                  : 'Turn on notifications first',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const Divider(indent: 66, endIndent: 18),
                          InkWell(
                            onTap: s.enabled ? pickTime : null,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  EditorialIconBadge(
                                    icon: Icons.access_time_rounded,
                                    accent: s.enabled
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                                    backgroundColor: s.enabled
                                        ? AppColors.primarySoft
                                        : AppColors.surfaceSubtle,
                                    size: 36,
                                    iconSize: 18,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Text(
                                      'Start time',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    _formatMinute(s.minuteOfDay),
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontFamily: AppColors.fontDisplay,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: AppColors.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(indent: 18, endIndent: 18),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ACTIVE DAYS',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (var d = 1; d <= 7; d++)
                                      FilterChip(
                                        label: Text(_dayLabels[d - 1]),
                                        selected: s.weekdays.contains(d),
                                        onSelected: s.enabled
                                            ? (on) {
                                                final days = {...s.weekdays};
                                                on
                                                    ? days.add(d)
                                                    : days.remove(d);
                                                if (days.isEmpty) return;
                                                service.updateSchedule(
                                                  s.copyWith(weekdays: days),
                                                );
                                              }
                                            : null,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (next != null) ...[
                    const SizedBox(height: 16),
                    StaggeredEntrance(
                      index: 1,
                      child: EditorialCard(
                        backgroundColor: nextSkipped
                            ? AppColors.surfaceSubtle
                            : AppColors.primarySoft,
                        borderColor: nextSkipped
                            ? AppColors.border
                            : AppColors.primary.withValues(alpha: 0.28),
                        showShadow: false,
                        padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                        child: Row(
                          children: [
                            EditorialIconBadge(
                              icon: nextSkipped
                                  ? Icons.event_busy_rounded
                                  : Icons.upcoming_rounded,
                              accent: nextSkipped
                                  ? AppColors.textSecondary
                                  : AppColors.primary,
                              backgroundColor: AppColors.surfaceElevated,
                              size: 36,
                              iconSize: 18,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    nextSkipped ? 'Skipped' : 'Next start',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${formatDate(next)} · ${formatTime(next)}',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontFamily: AppColors.fontDisplay,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => service.toggleSkip(next),
                              child: Text(
                                nextSkipped ? 'Undo skip' : 'Skip this one',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
