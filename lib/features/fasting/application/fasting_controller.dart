import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/fasting_repository.dart';
import '../domain/fasting_plan.dart';
import '../domain/fasting_session.dart';

/// App-wide fasting state: selected plan, the single active session,
/// completed sessions, daily hydration, and first-launch onboarding state.
/// With a [repository], state is restored on creation and saved after changes.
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

  /// Starts a session with the selected plan. No-op (returns null) when one
  /// is already active, so double taps cannot create two sessions.
  FastingSession? startFasting() {
    if (_active != null) return null;
    final start = now();
    final plan = _selectedPlan;
    _active = FastingSession(
      id: start.microsecondsSinceEpoch.toString(),
      planId: plan.id,
      planNameSnapshot: plan.name,
      startAt: start,
      plannedDurationMinutes: plan.fastingHours * 60,
    );
    unawaited(_repo?.saveActive(_active));
    notifyListeners();
    return _active;
  }

  /// Adjusts the start timestamp of the currently running session (clamped
  /// between 24 hours ago and [now]).
  void adjustActiveStartTime(DateTime newStartAt) {
    final active = _active;
    if (active == null) return;
    final current = now();
    final earliest = current.subtract(const Duration(hours: 24));
    var clamped = newStartAt;
    if (clamped.isAfter(current)) clamped = current;
    if (clamped.isBefore(earliest)) clamped = earliest;
    if (clamped.isAtSameMomentAs(active.startAt)) return;

    _active = FastingSession(
      id: active.id,
      planId: active.planId,
      planNameSnapshot: active.planNameSnapshot,
      startAt: clamped,
      plannedDurationMinutes: active.plannedDurationMinutes,
    );
    unawaited(_repo?.saveActive(_active));
    notifyListeners();
  }

  /// Completes the active session and returns it, or null if none is active.
  FastingSession? endFasting() {
    final active = _active;
    if (active == null) return null;
    final done = active.complete(now());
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

  /// Discards the active session without saving it to history.
  void cancelFasting() {
    if (_active == null) return;
    _active = null;
    unawaited(_repo?.saveActive(null));
    notifyListeners();
  }
}
