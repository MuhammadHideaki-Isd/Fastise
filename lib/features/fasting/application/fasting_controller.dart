import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/fasting_repository.dart';
import '../domain/fasting_plan.dart';
import '../domain/fasting_session.dart';
import '../domain/session_edit.dart';

/// End time and label for an imsak→maghrib fast (Ramadan or sunnah).
typedef DawnToDuskTarget = ({DateTime end, String name});

/// App-wide fasting state: selected plan, the single active session,
/// completed sessions, daily hydration, and first-launch onboarding state.
/// With a [repository], state is restored on creation and saved after every change.
class FastingController extends ChangeNotifier {
  FastingController({
    FastingPlan plan = FastingPlan.defaultPlan,
    DateTime Function()? clock,
    FastingRepository? repository,
    bool? hasSeenOnboarding,
  }) : _repo = repository,
       _selectedPlan = repository?.loadPlan() ?? plan,
       _active = repository?.loadActive(),
       _hasSeenOnboarding =
           hasSeenOnboarding ?? repository?.loadHasSeenOnboarding() ?? false,
       now = clock ?? DateTime.now {
    if (repository != null) {
      _completed.addAll(repository.loadCompleted());
      final todayKey = _dayKey(now());
      _waterDayKey = todayKey;
      _waterMl = repository.loadWaterMl(todayKey);
    }
  }

  static const int dailyWaterGoalMl = 2000;

  /// Injectable clock so timer logic can be tested.
  final DateTime Function() now;

  final FastingRepository? _repo;
  FastingPlan _selectedPlan;
  FastingSession? _active;
  final List<FastingSession> _completed = [];
  bool _hasSeenOnboarding;
  String? _waterDayKey;
  int _waterMl = 0;

  FastingPlan get selectedPlan => _selectedPlan;
  FastingSession? get activeSession => _active;
  bool get isFasting => _active != null;
  bool get hasSeenOnboarding => _hasSeenOnboarding;

  /// Today's logged water intake in milliliters (auto-resets on a new local day).
  int get todayWaterMl {
    final key = _dayKey(now());
    if (_waterDayKey != key) return 0;
    return _waterMl;
  }

  /// Completed sessions, newest first.
  List<FastingSession> get sessions => List.unmodifiable(_completed);

  static String _dayKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  /// Marks the first-time user guide as completed and persists it locally.
  void completeOnboarding() {
    if (_hasSeenOnboarding) return;
    _hasSeenOnboarding = true;
    unawaited(_repo?.saveHasSeenOnboarding(true));
    notifyListeners();
  }

  /// Changing the plan never touches a running session: it keeps its snapshot.
  void selectPlan(FastingPlan plan) {
    if (plan.id == _selectedPlan.id) return;
    _selectedPlan = plan;
    unawaited(_repo?.savePlan(plan));
    notifyListeners();
  }

  /// Adds or subtracts water (ml) for the current local date, clamped 0..5000.
  void addWater(int deltaMl) {
    final key = _dayKey(now());
    final current = _waterDayKey == key ? _waterMl : 0;
    final next = (current + deltaMl).clamp(0, 5000);
    if (_waterDayKey == key && next == _waterMl) return;
    _waterDayKey = key;
    _waterMl = next;
    unawaited(_repo?.saveWaterMl(key, next));
    notifyListeners();
  }

  /// Set by Ramadan mode: for a fast starting at `start`, the maghrib it
  /// should run to, or null to use the selected plan.
  DawnToDuskTarget? Function(DateTime start)? dawnToDuskTarget;

  /// Starts a session with the selected plan. No-op (returns null) when one
  /// is already active, so double taps cannot create two sessions. [at] is
  /// the start time for a scheduled auto-start (defaults to now). A
  /// [target] (imsak→maghrib fasts) replaces the plan's length.
  FastingSession? startFasting({DateTime? at, DawnToDuskTarget? target}) {
    if (_active != null) return null;
    final start = at ?? now();
    final plan = _selectedPlan;
    final dusk = target ?? dawnToDuskTarget?.call(start);
    final duskMinutes = dusk?.end.difference(start).inMinutes ?? 0;
    final useDusk = dusk != null && duskMinutes > 0;
    _active = FastingSession(
      id: start.microsecondsSinceEpoch.toString(),
      planId: useDusk ? FastingSession.dawnToDuskPlanId : plan.id,
      planNameSnapshot: useDusk ? dusk.name : plan.name,
      startAt: start,
      plannedDurationMinutes: useDusk ? duskMinutes : plan.fastingHours * 60,
    );
    unawaited(_repo?.saveActive(_active));
    notifyListeners();
    return _active;
  }

  /// Quick start-time shift from the Home card. The time is first clamped
  /// between 24 hours ago and [now], then goes through [editActiveStart], so
  /// it follows the same rules (no overlap) and marks the session as edited.
  /// Returns why it was refused, or null when applied (or nothing changed).
  SessionEditError? adjustActiveStartTime(DateTime newStartAt) {
    final active = _active;
    if (active == null) return null;
    final current = now();
    final earliest = current.subtract(maxSessionLength);
    var clamped = newStartAt;
    if (clamped.isAfter(current)) clamped = current;
    if (clamped.isBefore(earliest)) clamped = earliest;
    if (clamped.isAtSameMomentAs(active.startAt)) return null;
    return editActiveStart(clamped);
  }

  /// True when the running fast is longer than a session may be (someone
  /// forgot to end it). [endFasting] then saves it as 24 hours.
  bool get activeRunsTooLong {
    final active = _active;
    return active != null && active.elapsed(now()) > maxSessionLength;
  }

  /// Completes the active session and returns it, or null if none is active.
  FastingSession? endFasting() {
    final active = _active;
    if (active == null) return null;
    // A fast left running for days is saved as the 24-hour maximum and
    // marked as edited, so history stays within the edit rules and the
    // user can correct the end time later.
    final done = activeRunsTooLong
        ? active
              .complete(active.startAt.add(maxSessionLength))
              .withTimes(start: active.startAt)
        : active.complete(now());
    _completed.insert(0, done);
    _active = null;
    // History first, then clear active: a crash in between never loses it.
    unawaited(_repo?.saveCompleted(_completed));
    unawaited(_repo?.saveActive(null));
    notifyListeners();
    return done;
  }

  /// Removes a single completed session from history by id.
  bool deleteSession(String sessionId) {
    final before = _completed.length;
    _completed.removeWhere((s) => s.id == sessionId);
    if (_completed.length == before) return false;
    unawaited(_repo?.saveCompleted(_completed));
    notifyListeners();
    return true;
  }

  /// Populates a realistic 6-day history sample for demos/reviews without
  /// fabricating hidden stats: every session is a standard completed entry
  /// removable at any time via [deleteSession] or [resetData].
  void loadSampleDemoData() {
    final current = now();
    final baseDay = DateTime(current.year, current.month, current.day);
    const durationsMinutes = [985, 960, 1010, 940, 1085, 975];
    final demoSessions = <FastingSession>[];
    final realSessions = [
      for (final s in _completed)
        if (!s.id.startsWith('demo-')) s,
      ?_active,
    ];

    for (var i = 0; i < durationsMinutes.length; i++) {
      final daysAgo = i + 1;
      final start = DateTime(
        baseDay.year,
        baseDay.month,
        baseDay.day - daysAgo,
        19,
        30,
      );
      final mins = durationsMinutes[i];
      final end = start.add(Duration(minutes: mins));
      // Never put a demo fast on top of a real one (or in the future).
      final clash = validateSessionTimes(
        start: start,
        end: end,
        now: current,
        others: realSessions,
      );
      if (clash != null) continue;
      demoSessions.add(
        FastingSession(
          id: 'demo-${start.millisecondsSinceEpoch}',
          planId: '16-8',
          planNameSnapshot: '16:8',
          startAt: start,
          plannedDurationMinutes: 16 * 60,
        ).complete(end),
      );
    }

    _completed
      ..removeWhere((s) => s.id.startsWith('demo-'))
      ..addAll(demoSessions)
      ..sort((a, b) => b.startAt.compareTo(a.startAt));

    final key = _dayKey(current);
    _waterDayKey = key;
    if (_waterMl == 0) {
      _waterMl = 1250;
      unawaited(_repo?.saveWaterMl(key, _waterMl));
    }
    unawaited(_repo?.saveCompleted(_completed));
    notifyListeners();
  }

  /// Deletes the plan choice, the active session, hydration, and all history.
  void resetData() {
    _selectedPlan = FastingPlan.defaultPlan;
    _active = null;
    _completed.clear();
    _hasSeenOnboarding = false;
    _waterDayKey = null;
    _waterMl = 0;
    unawaited(_repo?.clearAll());
    notifyListeners();
  }

  /// Checks corrected times without saving: [sessionId] null means the
  /// running session (no end). Used by the edit screen for live feedback and
  /// by the edit methods themselves, so both apply the same rules.
  SessionEditError? validateEdit({
    String? sessionId,
    required DateTime start,
    DateTime? end,
  }) => validateSessionTimes(
    start: start,
    end: sessionId == null ? null : end,
    now: now(),
    others: sessionId == null
        ? _completed
        : [
            for (final s in _completed)
              if (s.id != sessionId) s,
            ?_active,
          ],
  );

  /// Corrects when the running session started. Returns why it was refused,
  /// or null on success. Its target end moves with it.
  SessionEditError? editActiveStart(DateTime start) {
    final active = _active;
    if (active == null) return null;
    final error = validateEdit(start: start);
    if (error != null) return error;
    _active = active.withTimes(start: start);
    unawaited(_repo?.saveActive(_active));
    notifyListeners();
    return null;
  }

  /// Corrects a completed session's start and end. Stats are derived from
  /// [sessions], so they update with the same notification.
  SessionEditError? editSession(String id, DateTime start, DateTime end) {
    final index = _completed.indexWhere((s) => s.id == id);
    if (index < 0) return null;
    final error = validateEdit(sessionId: id, start: start, end: end);
    if (error != null) return error;
    _completed[index] = _completed[index].withTimes(start: start, end: end);
    _completed.sort((a, b) => b.startAt.compareTo(a.startAt));
    unawaited(_repo?.saveCompleted(_completed));
    notifyListeners();
    return null;
  }

  /// Discards the active session without saving it to history.
  void cancelFasting() {
    if (_active == null) return;
    _active = null;
    unawaited(_repo?.saveActive(null));
    notifyListeners();
  }
}
