import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/insights.dart';

/// Monthly plan days and the optional weight log, stored on this device.
/// Weight tracking is off until the user switches it on.
class InsightsService extends ChangeNotifier {
  InsightsService({required this._prefs}) {
    _load();
  }

  static const _planKey = 'month_plan_days';
  static const _weightKey = 'weight_settings';
  static const _entriesKey = 'weight_entries';

  final SharedPreferences _prefs;

  Set<String> _planned = {};
  bool _weightEnabled = false;
  bool _weightNoteShown = false;
  double? _heightCm;
  double? _targetKg;
  List<WeightEntry> _entries = [];

  Set<String> get plannedDays => Set.unmodifiable(_planned);
  bool get weightEnabled => _weightEnabled;
  bool get weightNoteShown => _weightNoteShown;
  double? get heightCm => _heightCm;
  double? get targetKg => _targetKg;

  /// Oldest first.
  List<WeightEntry> get entries => List.unmodifiable(_entries);
  WeightEntry? get latest => _entries.isEmpty ? null : _entries.last;

  void _load() {
    _planned = {
      for (final k in _prefs.getStringList(_planKey) ?? const <String>[])
        if (parseDateKey(k) != null) k,
    };
    try {
      final w = jsonDecode(_prefs.getString(_weightKey) ?? '{}');
      if (w is Map) {
        _weightEnabled = w['enabled'] == true;
        _weightNoteShown = w['noteShown'] == true;
        final h = w['heightCm'];
        _heightCm = h is num && validateHeight(h.toDouble()) == null
            ? h.toDouble()
            : null;
        final t = w['targetKg'];
        _targetKg =
            t is num &&
                _heightCm != null &&
                validateTarget(t.toDouble(), _heightCm!) == null
            ? t.toDouble()
            : null;
      }
      final list = jsonDecode(_prefs.getString(_entriesKey) ?? '[]');
      _entries = [
        if (list is List)
          for (final e in list) ?WeightEntry.tryFromJson(e),
      ]..sort((a, b) => a.day.compareTo(b.day));
    } catch (_) {
      // Corrupt data: start clean rather than crash.
      _entries = [];
    }
  }

  Future<void> _saveWeight() => _prefs.setString(
    _weightKey,
    jsonEncode({
      'enabled': _weightEnabled,
      'noteShown': _weightNoteShown,
      'heightCm': _heightCm,
      'targetKg': _targetKg,
    }),
  );

  Future<void> _saveEntries() => _prefs.setString(
    _entriesKey,
    jsonEncode([for (final e in _entries) e.toJson()]),
  );

  // ---- month plan ----

  Future<void> togglePlanned(DateTime day) async {
    final key = dateKey(day);
    if (!_planned.remove(key)) _planned.add(key);
    await _prefs.setStringList(_planKey, _planned.toList()..sort());
    notifyListeners();
  }

  // ---- weight ----

  Future<void> setWeightEnabled(bool on) async {
    _weightEnabled = on;
    if (on) _weightNoteShown = true;
    await _saveWeight();
    notifyListeners();
  }

  /// Returns an error message, or null when saved. A target that the new
  /// height no longer allows is cleared rather than kept.
  Future<String?> setHeight(double? cm) async {
    final error = validateHeight(cm);
    if (error != null) return error;
    _heightCm = cm;
    if (_targetKg != null && validateTarget(_targetKg, cm!) != null) {
      _targetKg = null;
    }
    await _saveWeight();
    notifyListeners();
    return null;
  }

  /// Null [kg] removes the target. Needs a height first.
  Future<String?> setTarget(double? kg) async {
    final h = _heightCm;
    if (h == null) return 'Add your height first.';
    final error = validateTarget(kg, h);
    if (error != null) return error;
    _targetKg = kg;
    await _saveWeight();
    notifyListeners();
    return null;
  }

  Future<String?> addEntry(DateTime day, double? kg) async {
    final error = validateWeight(kg);
    if (error != null) return error;
    final key = dateKey(day);
    _entries
      ..removeWhere((e) => e.day == key)
      ..add(WeightEntry(key, kg!))
      ..sort((a, b) => a.day.compareTo(b.day));
    await _saveEntries();
    notifyListeners();
    return null;
  }

  Future<void> removeEntry(String day) async {
    _entries.removeWhere((e) => e.day == day);
    await _saveEntries();
    notifyListeners();
  }

  /// Part of "Reset all data".
  Future<void> clearAll() async {
    _planned = {};
    _weightEnabled = false;
    _weightNoteShown = false;
    _heightCm = null;
    _targetKg = null;
    _entries = [];
    for (final k in [_planKey, _weightKey, _entriesKey]) {
      await _prefs.remove(k);
    }
    notifyListeners();
  }
}

class InsightsScope extends InheritedNotifier<InsightsService> {
  const InsightsScope({
    super.key,
    required InsightsService service,
    required super.child,
  }) : super(notifier: service);

  static InsightsService? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<InsightsScope>()?.notifier;
}
