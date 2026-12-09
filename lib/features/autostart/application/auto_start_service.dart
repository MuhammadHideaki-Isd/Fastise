import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fasting/application/fasting_controller.dart';
import '../domain/auto_start.dart';

/// Stored auto-start state. Static so the background isolate that handles a
/// notification's Cancel action can use it without the app running.
abstract final class AutoStartStore {
  static const scheduleKey = 'auto_start_schedule';
  static const lastHandledKey = 'auto_start_last_handled';
  static const cancelledKey = 'auto_start_cancelled';

  static AutoStartSchedule schedule(SharedPreferences p) {
    try {
      final raw = p.getString(scheduleKey);
      return AutoStartSchedule.fromJson(raw == null ? null : jsonDecode(raw));
    } catch (_) {
      return const AutoStartSchedule();
    }
  }

  static DateTime? lastHandled(SharedPreferences p) =>
      DateTime.tryParse(p.getString(lastHandledKey) ?? '')?.toLocal();

  static Set<DateTime> cancelled(SharedPreferences p) => {
    for (final s in p.getStringList(cancelledKey) ?? const <String>[])
      if (DateTime.tryParse(s) case final d?) d.toLocal(),
  };

  static Future<void> setLastHandled(SharedPreferences p, DateTime slot) {
    final current = lastHandled(p);
    if (current != null && !slot.isAfter(current)) return Future.value();
    return p.setString(lastHandledKey, slot.toUtc().toIso8601String());
  }

  /// Marks [slot] cancelled: it is never started (or is discarded if it
  /// already was) and never reaches History. Keeps the last 20 only.
  static Future<void> recordCancel(SharedPreferences p, DateTime slot) async {
    final list = [
      ...?p.getStringList(cancelledKey),
      slot.toUtc().toIso8601String(),
    ];
    await p.setStringList(
      cancelledKey,
      list.length > 20 ? list.sublist(list.length - 20) : list,
    );
    await setLastHandled(p, slot);
  }
}

/// Starts scheduled fasts. Because sessions are timestamp based, a slot is
/// recorded with its scheduled start time whenever the app next runs (or by
/// a timer while it is open); the OS shows the "fast started" notification
/// on time either way (see ReminderService).
class AutoStartService extends ChangeNotifier with WidgetsBindingObserver {
  AutoStartService({required this._prefs})
    : _schedule = AutoStartStore.schedule(_prefs);

  final SharedPreferences _prefs;
  FastingController? _controller;
  AutoStartSchedule _schedule;
  Timer? _timer;

  AutoStartSchedule get schedule => _schedule;

  /// Imsak/maghrib for a day (set by Ramadan settings once a city is
  /// chosen). Needed for `followImsak` schedules.
  ImsakFor? imsakFor;
  DawnToDuskTarget? Function(DateTime slot)? targetFor;

  /// What a fast started from [slot] runs to, when it follows imsak.
  DawnToDuskTarget? targetForSlot(DateTime slot) =>
      _schedule.followImsak ? targetFor?.call(slot) : null;

  /// Future slots, as announced to the OS.
  List<DateTime> upcoming() {
    final c = _controller;
    if (c == null) return const [];
    return upcomingSlots(
      schedule: _schedule,
      now: c.now(),
      lastHandled: AutoStartStore.lastHandled(_prefs),
      active: c.activeSession,
      imsakFor: imsakFor,
    );
  }

  /// Next start, skipped days included, so the UI can offer "undo skip".
  DateTime? nextSlotIgnoringSkips() {
    final c = _controller;
    if (c == null) return null;
    final slots = upcomingSlots(
      schedule: _schedule.copyWith(skippedDays: const {}),
      now: c.now(),
      lastHandled: AutoStartStore.lastHandled(_prefs),
      active: c.activeSession,
      imsakFor: imsakFor,
    );
    return slots.isEmpty ? null : slots.first;
  }

  void attach(FastingController controller) {
    _controller = controller;
    WidgetsBinding.instance.addObserver(this);
    check();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // A Cancel tapped in the notification shade was saved by another
    // isolate; reload before deciding anything.
    unawaited(_prefs.reload().then((_) => check()));
  }

  /// Applies cancellations, records a due slot, and arms a timer for the
  /// next one. Safe to call any time.
  void check() {
    final c = _controller;
    if (c == null) return;
    final cancelled = AutoStartStore.cancelled(_prefs);
    final active = c.activeSession;
    if (active != null && cancelled.contains(active.startAt)) {
      c.cancelFasting();
    }
    final due = dueSlot(
      schedule: _schedule,
      now: c.now(),
      lastHandled: AutoStartStore.lastHandled(_prefs),
      active: c.activeSession,
      completed: c.sessions,
      imsakFor: imsakFor,
    );
    if (due != null && !cancelled.contains(due)) {
      unawaited(AutoStartStore.setLastHandled(_prefs, due));
      c.startFasting(at: due, target: targetForSlot(due));
    }
    _arm();
  }

  void _arm() {
    _timer?.cancel();
    final c = _controller;
    final next = upcoming();
    if (c == null || next.isEmpty) return;
    final wait = next.first.difference(c.now());
    // Timers far ahead are pointless: the app is re-checked on resume.
    if (wait > const Duration(hours: 25)) return;
    _timer = Timer(wait + const Duration(seconds: 1), check);
  }

  Future<void> _save() => _prefs.setString(
    AutoStartStore.scheduleKey,
    jsonEncode(_schedule.toJson()),
  );

  Future<void> updateSchedule(AutoStartSchedule next) async {
    final now = _controller?.now() ?? DateTime.now();
    // Changing the schedule never back-dates a start before this moment.
    _schedule = next.copyWith(since: now);
    await _save();
    notifyListeners();
    check();
  }

  /// Skips (or un-skips) the day of [slot] without switching the schedule off.
  Future<void> toggleSkip(DateTime slot) async {
    final key = dayKey(slot);
    final days = {..._schedule.skippedDays};
    if (!days.remove(key)) days.add(key);
    // Keep the stored list short: forget skipped days in the past.
    final today = dayKey(_controller?.now() ?? DateTime.now());
    days.removeWhere((d) => d.compareTo(today) < 0);
    _schedule = _schedule.copyWith(skippedDays: days);
    await _save();
    notifyListeners();
    check();
  }

  /// Cancel tapped while the app is running in the foreground.
  Future<void> cancelSlot(DateTime slot) async {
    await AutoStartStore.recordCancel(_prefs, slot);
    final c = _controller;
    if (c != null && c.activeSession?.startAt == slot) c.cancelFasting();
    notifyListeners();
    check();
  }
}

/// Gives screens access to the [AutoStartService] (absent in widget tests).
class AutoStartScope extends InheritedNotifier<AutoStartService> {
  const AutoStartScope({
    super.key,
    required AutoStartService service,
    required super.child,
  }) : super(notifier: service);

  static AutoStartService? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AutoStartScope>()?.notifier;
}
