import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../fasting/application/fasting_scope.dart';
import '../application/insights_service.dart';
import '../domain/insights.dart';

double? _parseNumber(String s) =>
    double.tryParse(s.trim().replaceAll(',', '.'));

String _kg(double v) => '${v.toStringAsFixed(1)} kg';

/// Optional weight log. Shown on its own: no fasting numbers here, no
/// advice, no praise or warnings — just entries, a chart and the
/// difference to a target the user chose.
class WeightScreen extends StatelessWidget {
  const WeightScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = InsightsScope.maybeOf(context);
    if (service == null) return const SizedBox.shrink();
    final latest = service.latest;
    final target = service.targetKg;

    return Scaffold(
      appBar: AppBar(title: const Text('Weight')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(
                  'Weight log',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFamily: AppColors.fontDisplay,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Optional and stored only on this device. Fastise does not '
                  'link your weight to fasting or suggest changes.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.48,
                  ),
                ),
                const SizedBox(height: 20),
                if (service.heightCm == null)
                  _HeightCard(service: service)
                else ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _Fact(
                                label: latest == null
                                    ? 'Latest'
                                    : 'Latest · ${formatDate(latest.date)}',
                                value: latest == null ? '—' : _kg(latest.kg),
                              ),
                              _Fact(
                                label: 'Target',
                                value: target == null ? 'Not set' : _kg(target),
                              ),
                            ],
                          ),
                          if (latest != null && target != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Difference to target: '
                              '${_kg((latest.kg - target).abs())}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (service.entries.length >= 2) ...[
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                        child: SizedBox(
                          height: 160,
                          child: CustomPaint(
                            painter: _WeightChart(
                              entries: service.entries,
                              target: target,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () => _addEntry(context, service),
                          child: const Text('Add weight'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _editBody(context, service),
                          child: const Text('Height & target'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (service.entries.isEmpty)
                    Text(
                      'No entries yet. Add one whenever you like; daily or '
                      'weekly both work.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    )
                  else ...[
                    Text(
                      'Entries · swipe to delete',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final e in service.entries.reversed)
                            Dismissible(
                              key: ValueKey(e.day),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                color: AppColors.errorSoft,
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 18),
                                child: const Text(
                                  'Delete',
                                  style: TextStyle(color: AppColors.error),
                                ),
                              ),
                              onDismissed: (_) => service.removeEntry(e.day),
                              child: ListTile(
                                title: Text(formatDate(e.date)),
                                trailing: Text(
                                  _kg(e.kg),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontFamily: AppColors.fontDisplay,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addEntry(BuildContext context, InsightsService service) async {
    final now = FastingScope.of(context).now();
    var day = DateTime(now.year, now.month, now.day);
    final field = TextEditingController(
      text: service.latest?.kg.toStringAsFixed(1) ?? '',
    );
    String? error;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add weight'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: day,
                    firstDate: DateTime(2000),
                    lastDate: now,
                  );
                  if (picked != null) setState(() => day = picked);
                },
                child: Text(formatDate(day, full: true)),
              ),
              TextField(
                controller: field,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Weight',
                  suffixText: 'kg',
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final e = await service.addEntry(day, _parseNumber(field.text));
                if (e == null) {
                  if (context.mounted) Navigator.of(context).pop();
                } else {
                  setState(() => error = e);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editBody(BuildContext context, InsightsService service) async {
    final height = TextEditingController(
      text: service.heightCm?.toStringAsFixed(0) ?? '',
    );
    final target = TextEditingController(
      text: service.targetKg?.toStringAsFixed(1) ?? '',
    );
    String? heightError;
    String? targetError;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Height & target'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: height,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Height',
                  suffixText: 'cm',
                  errorText: heightError,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: target,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Target (optional)',
                  suffixText: 'kg',
                  errorText: targetError,
                  errorMaxLines: 3,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final h = await service.setHeight(_parseNumber(height.text));
                final t = h != null
                    ? null
                    : await service.setTarget(
                        target.text.trim().isEmpty
                            ? null
                            : _parseNumber(target.text) ?? -1,
                      );
                setState(() {
                  heightError = h;
                  targetError = t;
                });
                if (h == null && t == null && context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeightCard extends StatefulWidget {
  const _HeightCard({required this.service});

  final InsightsService service;

  @override
  State<_HeightCard> createState() => _HeightCardState();
}

class _HeightCardState extends State<_HeightCard> {
  final _field = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your height',
              style: theme.textTheme.titleMedium?.copyWith(
                fontFamily: AppColors.fontDisplay,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Used only to check that a target weight is within a healthy '
              'range.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _field,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Height',
                suffixText: 'cm',
                errorText: _error,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                final e = await widget.service.setHeight(
                  _parseNumber(_field.text),
                );
                if (mounted) setState(() => _error = e);
              },
              child: const Text('Save height'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontFamily: AppColors.fontDisplay,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Weight over time in ink (not fasting green: weight is shown on its own),
/// with the target as a thin dashed line.
class _WeightChart extends CustomPainter {
  _WeightChart({required this.entries, required this.target});

  final List<WeightEntry> entries;
  final double? target;

  @override
  void paint(Canvas canvas, Size size) {
    final shown = entries.length > 30
        ? entries.sublist(entries.length - 30)
        : entries;
    final values = [for (final e in shown) e.kg, ?target];
    var lo = values.reduce(math.min);
    var hi = values.reduce(math.max);
    if (hi - lo < 2) {
      lo -= 1;
      hi += 1;
    }
    double y(double kg) => size.height - (kg - lo) / (hi - lo) * size.height;
    double x(int i) =>
        shown.length == 1 ? 0 : i / (shown.length - 1) * size.width;

    final t = target;
    if (t != null) {
      final dash = Paint()
        ..color = AppColors.textSecondary
        ..strokeWidth = 1;
      for (var dx = 0.0; dx < size.width; dx += 8) {
        canvas.drawLine(Offset(dx, y(t)), Offset(dx + 4, y(t)), dash);
      }
    }
    final path = Path();
    for (var i = 0; i < shown.length; i++) {
      final p = Offset(x(i), y(shown[i].kg));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.textPrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    final dot = Paint()..color = AppColors.textPrimary;
    for (var i = 0; i < shown.length; i++) {
      canvas.drawCircle(Offset(x(i), y(shown[i].kg)), 3.5, dot);
    }
  }

  @override
  bool shouldRepaint(_WeightChart old) =>
      old.entries != entries || old.target != target;
}
