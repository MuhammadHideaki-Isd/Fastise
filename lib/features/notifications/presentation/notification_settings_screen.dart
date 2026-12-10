import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../application/reminder_service.dart';
import '../domain/reminders.dart';

/// One-line state for the Profile row.
String reminderSummary(ReminderService service) {
  if (!service.permissions.notifications) return 'Off in phone settings';
  final s = service.settings;
  final on = [s.fastEndingSoon, s.targetReached, s.eatingWindowClosing];
  final count = on.where((v) => v).length;
  if (count == 0) return 'All reminders off';
  return '$count of 3 on · ${s.leadMinutes} min ahead';
}

/// Reminder toggles and lead time. Layout mirrors the plan selection screen.
class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = ReminderScope.maybeOf(context);
    if (service == null) return const SizedBox.shrink();
    final s = service.settings;
    final allowed = service.permissions.notifications;

    void update(ReminderSettings next) => service.updateSettings(next);

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(
                  'Reminders',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFamily: AppColors.fontDisplay,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Fastise schedules these on your phone when a fast starts '
                  'or ends. They arrive even if the app is closed or the '
                  'phone restarts.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.48,
                  ),
                ),
                const SizedBox(height: 20),
                if (!allowed) ...[
                  NotificationsOffCard(service: service),
                  const SizedBox(height: 12),
                ],
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _Toggle(
                        title: 'Fast ending soon',
                        subtitle: '${s.leadMinutes} min before your target',
                        value: s.fastEndingSoon,
                        enabled: allowed,
                        onChanged: (v) => update(s.copyWith(fastEndingSoon: v)),
                      ),
                      const Divider(indent: 18, endIndent: 18),
                      _Toggle(
                        title: 'Target reached',
                        subtitle: 'When the planned fasting time is done',
                        value: s.targetReached,
                        enabled: allowed,
                        onChanged: (v) => update(s.copyWith(targetReached: v)),
                      ),
                      const Divider(indent: 18, endIndent: 18),
                      _Toggle(
                        title: 'Eating window closing',
                        subtitle:
                            '${s.leadMinutes} min before it closes, after you '
                            'end a fast',
                        value: s.eatingWindowClosing,
                        enabled: allowed,
                        onChanged: (v) =>
                            update(s.copyWith(eatingWindowClosing: v)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text('Remind me ahead by', style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    for (final m in ReminderSettings.leadChoices)
                      ButtonSegment(value: m, label: Text('$m min')),
                  ],
                  selected: {s.leadMinutes},
                  onSelectionChanged: allowed
                      ? (v) => update(s.copyWith(leadMinutes: v.first))
                      : null,
                ),
                if (allowed && !service.permissions.exact) ...[
                  const SizedBox(height: 22),
                  Text(
                    'Reminders may arrive a few minutes late because exact '
                    'alarms are off for Fastise.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton(
                      onPressed: service.requestExactAlarms,
                      child: const Text('Allow exact alarms'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      value: value,
      onChanged: enabled ? onChanged : null,
      title: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontFamily: AppColors.fontDisplay,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: theme.textTheme.bodySmall?.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

/// Shown when the phone blocks Fastise notifications: says how to turn them
/// back on. Fasting keeps working either way.
class NotificationsOffCard extends StatelessWidget {
  const NotificationsOffCard({super.key, required this.service});

  final ReminderService service;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notifications are off',
              style: theme.textTheme.titleMedium?.copyWith(
                fontFamily: AppColors.fontDisplay,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Timers and history still work. To get reminders, open phone '
              'Settings > Apps > Fastise > Notifications and turn on '
              '"Allow notifications".',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: service.openNotificationSettings,
                  child: const Text('Open settings'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: service.requestPermission,
                  child: const Text('Ask again'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
