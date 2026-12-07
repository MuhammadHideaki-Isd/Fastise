import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/utils/formatters.dart';
import '../../autostart/application/auto_start_service.dart';
import '../../fasting/application/fasting_controller.dart';
import '../../notifications/domain/reminders.dart';
import '../domain/cities.dart';
import '../domain/dawn_to_dusk.dart';

class RamadanSettings {
  const RamadanSettings({
    this.ramadanMode = false,
    this.cityId,
    this.imsakReminder = true,
    this.maghribReminder = true,
    this.sunnahReminders = false,
    this.hijriOffset = 0,
  });

  /// Switched on by the user. Fastise never decides when Ramadan starts.
  final bool ramadanMode;
  final String? cityId;
  final bool imsakReminder;
  final bool maghribReminder;
  final bool sunnahReminders;

  /// Days added to the estimated Hijri date (−2…2) to match the official one.
  final int hijriOffset;

  static const maxHijriOffset = 2;

  RamadanSettings copyWith({
    bool? ramadanMode,
    String? cityId,
    bool? imsakReminder,
    bool? maghribReminder,
    bool? sunnahReminders,
    int? hijriOffset,
  }) => RamadanSettings(
    ramadanMode: ramadanMode ?? this.ramadanMode,
    cityId: cityId ?? this.cityId,
    imsakReminder: imsakReminder ?? this.imsakReminder,
    maghribReminder: maghribReminder ?? this.maghribReminder,
    sunnahReminders: sunnahReminders ?? this.sunnahReminders,
    hijriOffset: (hijriOffset ?? this.hijriOffset).clamp(
      -maxHijriOffset,
      maxHijriOffset,
    ),
  );

  Map<String, Object?> toJson() => {
    'ramadanMode': ramadanMode,
    'cityId': cityId,
    'imsakReminder': imsakReminder,
    'maghribReminder': maghribReminder,
    'sunnahReminders': sunnahReminders,
    'hijriOffset': hijriOffset,
  };

  static RamadanSettings fromJson(Object? json) {
    if (json is! Map) return const RamadanSettings();
    bool flag(String k, bool d) => json[k] is bool ? json[k] as bool : d;
    final offset = json['hijriOffset'];
    final city = json['cityId'];
    return RamadanSettings(
      ramadanMode: flag('ramadanMode', false),
      cityId: City.byId(city is String ? city : null)?.id,
      imsakReminder: flag('imsakReminder', true),
      maghribReminder: flag('maghribReminder', true),
      sunnahReminders: flag('sunnahReminders', false),
      hijriOffset: offset is int
          ? offset.clamp(-maxHijriOffset, maxHijriOffset)
          : 0,
    );
  }
}

const _idBase = 200000000;

int _dayNotificationId(DateTime at, int k) =>
    _idBase + at.toUtc().difference(DateTime.utc(2020)).inMinutes * 4 + k;

/// Ramadan mode, city, sunnah reminders and the Hijri estimate. Provides
/// imsak/maghrib to the fasting controller and to auto-start.
class RamadanService extends ChangeNotifier {
  RamadanService({required this._prefs}) : _settings = _load(_prefs);

  static const _key = 'ramadan_settings';

  final SharedPreferences _prefs;
  RamadanSettings _settings;
  FastingController? _controller;
  AutoStartService? _autoStart;

  RamadanSettings get settings => _settings;
  City? get city => City.byId(_settings.cityId);

  static RamadanSettings _load(SharedPreferences p) {
    try {
      final raw = p.getString(_key);
      return RamadanSettings.fromJson(raw == null ? null : jsonDecode(raw));
    } catch (_) {
      return const RamadanSettings();
    }
  }

  DawnToDusk? timesFor(DateTime day) {
    final c = city;
    return c == null ? null : dawnToDusk(c, day);
  }

  DateTime _now() => _controller?.now() ?? DateTime.now();

  void attach(FastingController controller, AutoStartService autoStart) {
    _controller = controller;
    _autoStart = autoStart;
    controller.dawnToDuskTarget = _manualTarget;
    autoStart.imsakFor = (day) => timesFor(day)?.imsak;
    autoStart.targetFor = (slot) {
      final t = timesFor(slot);
      if (t == null) return null;
      return (
        end: t.maghrib,
        name: _settings.ramadanMode ? 'Ramadan' : 'Sunnah',
      );
    };
    autoStart.check();
  }

  /// In Ramadan mode a fast started by hand before maghrib runs to maghrib.
  DawnToDuskTarget? _manualTarget(DateTime start) {
    if (!_settings.ramadanMode) return null;
    final t = timesFor(start);
    if (t == null || !start.isBefore(t.maghrib)) return null;
    return (end: t.maghrib, name: 'Ramadan');
  }

  Future<void> update(RamadanSettings next) async {
    _settings = next;
    await _prefs.setString(_key, jsonEncode(next.toJson()));
    notifyListeners();
    // A new city moves imsak-based auto-starts.
    _autoStart?.check();
  }

  HijriDay hijriToday() => hijriFor(_now(), offsetDays: _settings.hijriOffset);

  List<SunnahDay> upcomingSunnah({int days = 60}) =>
      upcomingSunnahDays(_now(), days: days, offsetDays: _settings.hijriOffset);

  /// Imsak/maghrib notices for the next week (Ramadan mode) and a
  /// "tomorrow is a sunnah fasting day" notice the evening before.
  List<Reminder> reminders() {
    final now = _now();
    final s = _settings;
    final out = <Reminder>[];
    final c = city;
    if (s.ramadanMode && c != null) {
      for (var i = 0; i < 7; i++) {
        final day = DateTime(now.year, now.month, now.day + i);
        final t = dawnToDusk(c, day);
        if (s.imsakReminder && t.imsak.isAfter(now)) {
          out.add(
            Reminder(
              ReminderKind.imsak,
              t.imsak,
              'Imsak ${formatTime(t.imsak)}',
              'Subuh is at ${formatTime(t.subuh)} in ${c.name}.',
              id: _dayNotificationId(t.imsak, 0),
            ),
          );
        }
        if (s.maghribReminder && t.maghrib.isAfter(now)) {
          out.add(
            Reminder(
              ReminderKind.maghrib,
              t.maghrib,
              'Maghrib ${formatTime(t.maghrib)}',
              'Time to break the fast in ${c.name}. End it in Fastise when '
                  'you eat.',
              id: _dayNotificationId(t.maghrib, 1),
            ),
          );
        }
      }
    }
    if (s.sunnahReminders) {
      for (final d in upcomingSunnah(days: 15)) {
        final at = DateTime(d.date.year, d.date.month, d.date.day - 1, 20);
        if (!at.isAfter(now)) continue;
        out.add(
          Reminder(
            ReminderKind.sunnahTomorrow,
            at,
            'Tomorrow: ${d.kind.label}',
            '≈ ${d.hijri.label}. Estimated date; the official one can differ '
                'by a day.',
            id: _dayNotificationId(at, 2),
          ),
        );
      }
    }
    return out;
  }
}

class RamadanScope extends InheritedNotifier<RamadanService> {
  const RamadanScope({
    super.key,
    required RamadanService service,
    required super.child,
  }) : super(notifier: service);

  static RamadanService? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RamadanScope>()?.notifier;
}
