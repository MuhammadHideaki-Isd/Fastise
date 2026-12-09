import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../autostart/application/auto_start_service.dart';
import '../../fasting/application/fasting_controller.dart';
import '../../ramadan/application/ramadan_service.dart';
import '../domain/reminders.dart';

/// What the phone currently allows. Both are true off Android.
class ReminderPermissions {
  const ReminderPermissions({required this.notifications, required this.exact});

  /// Android 13+: POST_NOTIFICATIONS granted (or app notifications on).
  final bool notifications;

  /// Android 12+: exact alarms allowed. Without it reminders still fire, but
  /// the system may delay them by several minutes.
  final bool exact;
}

/// The notification plugin behind an interface so tests can use a fake.
abstract interface class ReminderPlatform {
  Future<void> init();
  Future<ReminderPermissions> permissions();
  Future<void> requestNotifications();
  Future<void> requestExactAlarms();
  Future<void> openNotificationSettings();

  /// Makes [reminders] the pending set: pending Fastise notifications that
  /// are not in it are cancelled; ones already shown are left alone.
  Future<void> replace(List<Reminder> reminders, {required bool exact});
}

/// Keeps scheduled reminders in sync with the fasting state and the user's
/// reminder settings. Scheduling lives in the OS (survives app kill and,
/// through the plugin's boot receiver, a reboot).
class ReminderService extends ChangeNotifier with WidgetsBindingObserver {
  ReminderService({required SharedPreferences prefs, required this._platform})
    : _prefs = prefs,
      _settings = _loadSettings(prefs);

  static const _settingsKey = 'reminder_settings';
  static const _askedKey = 'reminder_permission_asked';

  final SharedPreferences _prefs;
  final ReminderPlatform _platform;
  FastingController? _controller;
  AutoStartService? _autoStart;
  RamadanService? _ramadan;
  ReminderSettings _settings;
  ReminderPermissions _permissions = const ReminderPermissions(
    notifications: true,
    exact: true,
  );
  String? _lastScheduled;

  ReminderSettings get settings => _settings;
  ReminderPermissions get permissions => _permissions;

  static ReminderSettings _loadSettings(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(_settingsKey);
      return ReminderSettings.fromJson(raw == null ? null : jsonDecode(raw));
    } catch (_) {
      return const ReminderSettings();
    }
  }

  /// Starts following [controller] (and [autoStart], whose upcoming slots
  /// are announced ahead). Call once at app start.
  Future<void> attach(
    FastingController controller, {
    AutoStartService? autoStart,
    RamadanService? ramadan,
  }) async {
    _controller = controller;
    _autoStart = autoStart;
    _ramadan = ramadan;
    await _guard(_platform.init);
    await refreshPermissions();
    controller.addListener(_onFastingChanged);
    autoStart?.addListener(_onFastingChanged);
    ramadan?.addListener(_onFastingChanged);
    WidgetsBinding.instance.addObserver(this);
    await _sync();
  }

  @override
  void dispose() {
    _controller?.removeListener(_onFastingChanged);
    _autoStart?.removeListener(_onFastingChanged);
    _ramadan?.removeListener(_onFastingChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Permissions can change in system settings while the app is in the
  /// background, so re-check when the user comes back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refreshPermissions().then((_) => _sync()));
    }
  }

  void _onFastingChanged() {
    final c = _controller;
    // Ask once, in context: the first time the user starts a fast.
    if (c != null && c.isFasting && !(_prefs.getBool(_askedKey) ?? false)) {
      unawaited(requestPermission());
    }
    unawaited(_sync());
  }

  Future<void> updateSettings(ReminderSettings next) async {
    _settings = next;
    notifyListeners();
    await _prefs.setString(_settingsKey, jsonEncode(next.toJson()));
    await _sync();
  }

  /// Shows the system dialog (Android 13+). After a denial Android stops
  /// showing it; then [openNotificationSettings] is the way back.
  Future<void> requestPermission() async {
    await _prefs.setBool(_askedKey, true);
    await _guard(_platform.requestNotifications);
    await refreshPermissions();
    await _sync();
  }

  Future<void> requestExactAlarms() => _guard(_platform.requestExactAlarms);

  Future<void> openNotificationSettings() =>
      _guard(_platform.openNotificationSettings);

  Future<void> refreshPermissions() async {
    try {
      final p = await _platform.permissions();
      final changed =
          p.notifications != _permissions.notifications ||
          p.exact != _permissions.exact;
      _permissions = p;
      if (changed) notifyListeners();
    } catch (e) {
      debugPrint('Fastise reminders: permission check failed: $e');
    }
  }

  Future<void> _sync() async {
    final c = _controller;
    if (c == null) return;
    final reminders = [
      ...plannedReminders(
        active: c.activeSession,
        lastCompleted: c.sessions.isEmpty ? null : c.sessions.first,
        settings: _settings,
        now: c.now(),
      ),
      ...autoStartReminders(
        slots: _autoStart?.upcoming() ?? const [],
        fastingHours: c.selectedPlan.fastingHours,
        planName: c.selectedPlan.name,
        settings: _settings,
        targetFor: _autoStart?.targetForSlot,
      ),
      ...?_ramadan?.reminders(),
    ];
    final key = '${_permissions.exact}|$reminders';
    if (key == _lastScheduled) return;
    _lastScheduled = key;
    await _guard(() => _platform.replace(reminders, exact: _permissions.exact));
  }

  /// Notification failures must never break fasting: log and carry on.
  Future<void> _guard(Future<void> Function() call) async {
    try {
      await call();
    } catch (e) {
      debugPrint('Fastise reminders: $e');
    }
  }
}

/// Gives screens access to the [ReminderService]. Optional: widget tests and
/// platforms without notifications simply omit it.
class ReminderScope extends InheritedNotifier<ReminderService> {
  const ReminderScope({
    super.key,
    required ReminderService service,
    required super.child,
  }) : super(notifier: service);

  static ReminderService? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReminderScope>()?.notifier;
}
