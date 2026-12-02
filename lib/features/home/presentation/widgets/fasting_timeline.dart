import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';

/// One fasting cycle (fasting window, then eating window) drawn to scale.
/// With [elapsed], a marker shows where "now" sits in the cycle. The cycle
/// is only a picture of the plan: it never ends or changes a session.
class FastingTimeline extends StatelessWidget {
  const FastingTimeline({
    super.key,
    required this.fastingHours,
    required this.eatingHours,
    this.elapsed,
  });

  final int fastingHours;
  final int eatingHours;

  /// Null when no session is running (no marker).
  final Duration? elapsed;

  static const _barHeight = 12.0;
  static const _marker = 20.0;

  @override
  Widget build(BuildContext context) {
    final total = fastingHours + eatingHours;
    final fraction = elapsed == null || total <= 0
        ? null
        : (elapsed!.inSeconds / (total * 3600)).clamp(0.0, 1.0);

    return Semantics(
      label:
          'Fasting $fastingHours hours, then eating $eatingHours hours'
          '${fraction == null ? '' : ', ${(fraction * 100).round()}% through the cycle'}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              return SizedBox(
                height: _marker,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: fastingHours,
                          child: const _Segment(
                            color: AppColors.primary,
                            left: true,
                            gap: true,
                          ),
                        ),
                        Expanded(
                          flex: eatingHours,
                          child: const _Segment(
                            color: AppColors.primarySoft,
                            left: false,
                            gap: false,
                          ),
                        ),
                      ],
                    ),
                    if (fraction != null)
                      Positioned(
                        left: (box.maxWidth - _marker) * fraction,
                        child: Container(
                          width: _marker,
                          height: _marker,
                          decoration: BoxDecoration(
                            color: AppColors.primaryDark,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 20,
            runSpacing: 4,
            children: [
              _Legend(AppColors.primary, 'Fasting $fastingHours h'),
              _Legend(AppColors.primarySoft, 'Eating $eatingHours h'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.color, required this.left, required this.gap});

  final Color color;
  final bool left;
  final bool gap;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(FastingTimeline._barHeight / 2);
    return Padding(
      padding: EdgeInsets.only(right: gap ? 2 : 0),
      child: Container(
        height: FastingTimeline._barHeight,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.horizontal(
            left: left ? r : Radius.zero,
            right: left ? Radius.zero : r,
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.text);

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: color == AppColors.primarySoft
                ? Border.all(color: AppColors.primary.withValues(alpha: 0.4))
                : null,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
