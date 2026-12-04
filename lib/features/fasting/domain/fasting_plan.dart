class FastingPlan {
  const FastingPlan({
    required this.id,
    required this.name,
    required this.fastingHours,
    required this.eatingHours,
  });

  factory FastingPlan.custom(int fastingHours) {
    final clamped = fastingHours.clamp(12, 23);
    return FastingPlan(
      id: 'custom-$clamped',
      name: '$clamped:${24 - clamped}',
      fastingHours: clamped,
      eatingHours: 24 - clamped,
    );
  }

  final String id;
  final String name;
  final int fastingHours;
  final int eatingHours;

  bool get isCustom => id.startsWith('custom-');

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

  /// Returns null for unknown ids (e.g. malformed stored data).
  static FastingPlan? byId(String? id) {
    if (id == null) return null;
    for (final plan in presets) {
      if (plan.id == id) return plan;
    }
    if (id.startsWith('custom-')) {
      final hours = int.tryParse(id.substring('custom-'.length));
      if (hours != null && hours >= 12 && hours <= 23) {
        return FastingPlan.custom(hours);
      }
    }
    return null;
  }
}
