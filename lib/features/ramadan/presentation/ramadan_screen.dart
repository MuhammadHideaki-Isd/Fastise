import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../autostart/application/auto_start_service.dart';
import '../../autostart/domain/auto_start.dart';
import '../../fasting/application/fasting_scope.dart';
import '../application/ramadan_service.dart';
import '../domain/cities.dart';
import '../domain/dawn_to_dusk.dart';

/// One-line state for the Profile row.
String ramadanSummary(RamadanService s) {
  final city = s.city?.name ?? 'No city';
  return s.settings.ramadanMode ? 'Ramadan mode on · $city' : city;
}

bool _isMonThuImsak(AutoStartSchedule s) =>
    s.enabled &&
    s.followImsak &&
    s.weekdays.length == 2 &&
    s.weekdays.containsAll({1, 4});

bool _isDailyImsak(AutoStartSchedule s) =>
    s.enabled && s.followImsak && s.weekdays.length == 7;

/// Ramadan mode, city, imsak/maghrib reminders and sunnah fasting. Layout
/// mirrors the plan selection screen.
class RamadanScreen extends StatelessWidget {
  const RamadanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = RamadanScope.maybeOf(context);
    if (service == null) return const SizedBox.shrink();
    final autoStart = AutoStartScope.maybeOf(context);
    final s = service.settings;
    final city = service.city;
    final now = FastingScope.of(context).now();
    final today = city == null ? null : service.timesFor(now);
    final hijri = service.hijriToday();
    final sunnah = service.upcomingSunnah().take(3).toList();
    final schedule = autoStart?.schedule ?? const AutoStartSchedule();

    void update(RamadanSettings next) => service.update(next);

    Future<void> setImsakSchedule(bool on, Set<int> days) async {
      if (autoStart == null) return;
      await autoStart.updateSchedule(
        on
            ? schedule.copyWith(
                enabled: true,
                followImsak: true,
                weekdays: days,
              )
            : schedule.copyWith(enabled: false, followImsak: false),
      );
    }

    Widget section(String text) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: AppColors.textSecondary,
          letterSpacing: 1.1,
        ),
      ),
    );

    Widget toggle({
      required String title,
      required String subtitle,
      required bool value,
      required ValueChanged<bool>? onChanged,
    }) => SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      value: value,
      onChanged: onChanged,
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

    return Scaffold(
      appBar: AppBar(title: const Text('Ramadan & sunnah')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(
                  'Imsak to maghrib',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFamily: AppColors.fontDisplay,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Times are calculated on this phone with Kemenag RI '
                  'parameters for the city you pick. No location access.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.48,
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () async {
                      final id = await Navigator.of(context).push<String>(
                        MaterialPageRoute(
                          builder: (_) => CityPickerScreen(selected: s.cityId),
                        ),
                      );
                      if (id != null) update(s.copyWith(cityId: id));
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  city?.name ?? 'Choose a city',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontFamily: AppColors.fontDisplay,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  today == null
                                      ? 'Needed for imsak and maghrib'
                                      : 'Today: imsak '
                                            '${formatTime(today.imsak)} · '
                                            'maghrib '
                                            '${formatTime(today.maghrib)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                section('RAMADAN'),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      toggle(
                        title: 'Ramadan mode',
                        subtitle:
                            'You switch it on and off; Fastise never decides '
                            'when Ramadan starts. Fasts run to maghrib.',
                        value: s.ramadanMode,
                        onChanged: city == null
                            ? null
                            : (v) => update(s.copyWith(ramadanMode: v)),
                      ),
                      const Divider(indent: 18, endIndent: 18),
                      toggle(
                        title: 'Imsak reminder',
                        subtitle: 'At imsak, 10 min before subuh',
                        value: s.imsakReminder,
                        onChanged: s.ramadanMode
                            ? (v) => update(s.copyWith(imsakReminder: v))
                            : null,
                      ),
                      const Divider(indent: 18, endIndent: 18),
                      toggle(
                        title: 'Maghrib reminder',
                        subtitle: 'At maghrib',
                        value: s.maghribReminder,
                        onChanged: s.ramadanMode
                            ? (v) => update(s.copyWith(maghribReminder: v))
                            : null,
                      ),
                      if (autoStart != null) ...[
                        const Divider(indent: 18, endIndent: 18),
                        toggle(
                          title: 'Start at imsak every day',
                          subtitle: 'Uses Auto-start, with Cancel each time',
                          value: _isDailyImsak(schedule),
                          onChanged: s.ramadanMode
                              ? (v) =>
                                    setImsakSchedule(v, {1, 2, 3, 4, 5, 6, 7})
                              : null,
                        ),
                      ],
                    ],
                  ),
                ),
                section('SUNNAH FASTING'),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      if (autoStart != null) ...[
                        toggle(
                          title: 'Monday & Thursday',
                          subtitle:
                              'Auto-start at imsak, ends at maghrib. Replaces '
                              'your other Auto-start schedule.',
                          value: _isMonThuImsak(schedule),
                          onChanged: city == null
                              ? null
                              : (v) => setImsakSchedule(v, {1, 4}),
                        ),
                        const Divider(indent: 18, endIndent: 18),
                      ],
                      toggle(
                        title: 'Ayyamul Bidh, Arafah, Asyura',
                        subtitle: 'A reminder at 20:00 the evening before',
                        value: s.sunnahReminders,
                        onChanged: (v) =>
                            update(s.copyWith(sunnahReminders: v)),
                      ),
                      for (final d in sunnah) ...[
                        const Divider(indent: 18, endIndent: 18),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  d.kind.label,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  '${formatDate(d.date)} · ≈ ${d.hijri.day} '
                                  '${hijriMonthNames[d.hijri.month - 1]}',
                                  textAlign: TextAlign.end,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                section('HIJRI DATE'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Today, estimated',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    // Sora has no ≈ glyph; "estimated" is
                                    // already in the label above.
                                    hijri.label,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontFamily: AppColors.fontDisplay,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton.outlined(
                              tooltip: 'One day earlier',
                              onPressed:
                                  s.hijriOffset >
                                      -RamadanSettings.maxHijriOffset
                                  ? () => update(
                                      s.copyWith(
                                        hijriOffset: s.hijriOffset - 1,
                                      ),
                                    )
                                  : null,
                              icon: const Icon(Icons.remove_rounded),
                            ),
                            const SizedBox(width: 4),
                            IconButton.outlined(
                              tooltip: 'One day later',
                              onPressed:
                                  s.hijriOffset < RamadanSettings.maxHijriOffset
                                  ? () => update(
                                      s.copyWith(
                                        hijriOffset: s.hijriOffset + 1,
                                      ),
                                    )
                                  : null,
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Calculated, not announced. The official date can '
                          'differ by a day; shift it here to match. Sunnah '
                          'reminders follow the shifted date.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Manual city choice (no GPS). Returns the chosen city id.
class CityPickerScreen extends StatefulWidget {
  const CityPickerScreen({super.key, this.selected});

  final String? selected;

  @override
  State<CityPickerScreen> createState() => _CityPickerScreenState();
}

class _CityPickerScreenState extends State<CityPickerScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = _query.trim().toLowerCase();
    final cities = [
      for (final c in indonesianCities)
        if (q.isEmpty ||
            c.name.toLowerCase().contains(q) ||
            c.province.toLowerCase().contains(q))
          c,
    ];
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Choose city')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search city or province',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: border,
                      enabledBorder: border,
                    ),
                  ),
                ),
                Expanded(
                  child: cities.isEmpty
                      ? Center(
                          child: Text(
                            'No city matches “$_query”.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          itemCount: cities.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (context, i) {
                            final c = cities[i];
                            final selected = c.id == widget.selected;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                c.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontFamily: AppColors.fontDisplay,
                                  fontWeight: FontWeight.w600,
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                c.province,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              trailing: selected
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: AppColors.primary,
                                    )
                                  : null,
                              onTap: () => Navigator.of(context).pop(c.id),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
