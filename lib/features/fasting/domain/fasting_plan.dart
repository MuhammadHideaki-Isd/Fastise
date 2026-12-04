class FastingPlan {
  const FastingPlan({
    required this.id,
    required this.name,
    required this.fastingHours,
    required this.eatingHours,
  });

  final String id;
  final String name;
  final int fastingHours;
  final int eatingHours;

  Duration get fastingDuration => Duration(hours: fastingHours);

  static const presets = <FastingPlan>[
    FastingPlan(id: '14-10', name: '14:10', fastingHours: 14, eatingHours: 10),
    FastingPlan(id: '16-8', name: '16:8', fastingHours: 16, eatingHours: 8),
    FastingPlan(id: '18-6', name: '18:6', fastingHours: 18, eatingHours: 6),
    FastingPlan(id: '20-4', name: '20:4', fastingHours: 20, eatingHours: 4),
  ];

  static const defaultPlan = FastingPlan(
    id: '16-8',
    name: '16:8',
    fastingHours: 16,
    eatingHours: 8,
  );

  static const customMinHours = 12;
  static const customMaxHours = 23;

  bool get isCustom => id.startsWith(_customPrefix);

  static const _customPrefix = 'custom-';

  /// A user-defined plan. Null outside 12–23 fasting hours, so a plan can
  /// never ask for 24 hours or more.
  static FastingPlan? custom(int fastingHours) {
    if (fastingHours < customMinHours || fastingHours > customMaxHours) {
      return null;
    }
    final eating = 24 - fastingHours;
    return FastingPlan(
      id: '$_customPrefix$fastingHours',
      name: '$fastingHours:$eating',
      fastingHours: fastingHours,
      eatingHours: eating,
    );
  }

  /// Returns null for unknown ids (e.g. malformed stored data).
  static FastingPlan? byId(String? id) {
    for (final plan in presets) {
      if (plan.id == id) return plan;
    }
    if (id != null && id.startsWith(_customPrefix)) {
      final hours = int.tryParse(id.substring(_customPrefix.length));
      if (hours != null) return custom(hours);
    }
    return null;
  }
}
