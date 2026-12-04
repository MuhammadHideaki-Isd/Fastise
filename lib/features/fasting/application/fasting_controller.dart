import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/fasting_repository.dart';
import '../domain/fasting_plan.dart';
import '../domain/fasting_session.dart';
import '../domain/session_edit.dart';

/// App-wide fasting state: selected plan, the single active session,
/// completed sessions, and first-launch onboarding state. With a [repository],
/// state is restored on creation and saved after every change.
/// End time and label for an imsak→maghrib fast (Ramadan or sunnah).
typedef DawnToDuskTarget = ({DateTime end, String name});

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
    if (repository != null) _completed.addAll(repository.loadCompleted());
  }

  /// Injectable clock so timer logic can be tested.
  final DateTime Function() now;

  final FastingRepository? _repo;
  FastingPlan _selectedPlan;
  FastingSession? _active;
  final List<FastingSession> _completed = [];
  bool _hasSeenOnboarding;

  FastingPlan get selectedPlan => _selectedPlan;
  FastingSession? get activeSession => _active;
  bool get isFasting => _active != null;
  bool get hasSeenOnboarding => _hasSeenOnboarding;

  /// Completed sessions, newest first.
  List<FastingSession> get sessions => List.unmodifiable(_completed);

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
      planId: useDusk ? 'dawn-to-dusk' : plan.id,
      planNameSnapshot: useDusk ? dusk.name : plan.name,
      startAt: start,
      plannedDurationMinutes: useDusk ? duskMinutes : plan.fastingHours * 60,
    );
    unawaited(_repo?.saveActive(_active));
    notifyListeners();
    return _active;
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

  /// Deletes the plan choice, the active session, and all history.
  void resetData() {
    _selectedPlan = FastingPlan.defaultPlan;
    _active = null;
    _completed.clear();
    _hasSeenOnboarding = false;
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
