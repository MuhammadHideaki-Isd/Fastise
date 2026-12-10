import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/ambient_canvas.dart';
import '../../../shared/widgets/editorial_surfaces.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../fasting/application/fasting_scope.dart';
import '../application/insights_service.dart';
import '../domain/insights.dart';

double? _parseNumber(String s) =>
    double.tryParse(s.trim().replaceAll(',', '.'));

String _kg(double v) => '${v.toStringAsFixed(1)} kg';

/// Optional weight log styled in the Withings+ Editorial Bone & Forest language:
/// neutral facts only (no diet/fasting coupling or praise/warnings), smooth
/// animated cubic Bezier trend curve, Bento summary tiles, and tactile bottom sheets.
class WeightScreen extends StatelessWidget {
  const WeightScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = InsightsScope.maybeOf(context);
    if (service == null) return const SizedBox.shrink();
    final latest = service.latest;
    final target = service.targetKg;
    final entries = service.entries;
    final chartDuration = AppMotion.resolve(context, AppMotion.long);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Weight'),
      ),
      body: AmbientBackdrop(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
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
                    StaggeredEntrance(child: _HeightCard(service: service))
                  else ...[
                    StaggeredEntrance(
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: StatCard(
                                tone: StatCardTone.water,
                                icon: Icons.monitor_weight_outlined,
                                label: latest == null
                                    ? 'Latest'
                                    : 'Latest · ${formatDate(latest.date)}',
                                value: latest == null ? '—' : _kg(latest.kg),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: StatCard(
                                tone: StatCardTone.neutral,
                                icon: Icons.flag_outlined,
                                label: 'Target',
                                value: target == null ? 'Not set' : _kg(target),
                                sublabel: (latest != null && target != null)
                                    ? '${_kg((latest.kg - target).abs())} difference'
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (entries.length >= 2) ...[
                      const SizedBox(height: 14),
                      StaggeredEntrance(
                        index: 1,
                        child: EditorialCard(
                          radius: 24,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const EditorialIconBadge(
                                    icon: Icons.show_chart_rounded,
                                    accent: AppColors.water,
                                    backgroundColor: AppColors.waterSoft,
                                    size: 28,
                                    iconSize: 15,
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      'Trend (${math.min(30, entries.length)} entries)',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontFamily: AppColors.fontDisplay,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  if (target != null)
                                    Text(
                                      'Target ${_kg(target)}',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                height: 164,
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween<double>(
                                    begin: chartDuration == Duration.zero
                                        ? 1.0
                                        : 0.0,
                                    end: 1.0,
                                  ),
                                  duration: chartDuration,
                                  curve: AppMotion.standard,
                                  builder: (context, anim, _) => CustomPaint(
                                    painter: _WeightChart(
                                      entries: entries,
                                      target: target,
                                      progress: anim,
                                    ),
                                    child: const SizedBox.expand(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TactileScale(
                            child: FilledButton.icon(
                              onPressed: () => _addEntry(context, service),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Add weight'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TactileScale(
                            child: OutlinedButton.icon(
                              onPressed: () => _editBody(context, service),
                              icon: const Icon(Icons.tune_rounded, size: 17),
                              label: const Text('Height & target'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (entries.isEmpty)
                      const EmptyState(
                        icon: Icons.monitor_weight_outlined,
                        title: 'No entries yet',
                        message:
                            'Add one whenever you like; daily or weekly both work.',
                      )
                    else ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'ENTRIES',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                          Text(
                            'Swipe left to delete',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      EditorialCard(
                        child: Column(
                          children: [
                            for (
                              var idx = entries.length - 1;
                              idx >= 0;
                              idx--
                            ) ...[
                              if (idx < entries.length - 1)
                                const Divider(indent: 58, endIndent: 16),
                              _buildEntryRow(
                                theme,
                                service,
                                entries[idx],
                                idx > 0 ? entries[idx - 1] : null,
                              ),
                            ],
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
      ),
    );
  }

  Widget _buildEntryRow(
    ThemeData theme,
    InsightsService service,
    WeightEntry entry,
    WeightEntry? previous,
  ) {
    final delta = previous == null ? null : entry.kg - previous.kg;
    final String? deltaLabel;
    if (delta == null || delta.abs() < 0.05) {
      deltaLabel = null;
    } else {
      deltaLabel = '${delta > 0 ? '+' : ''}${delta.toStringAsFixed(1)} kg';
    }

    return Dismissible(
      key: ValueKey(entry.day),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.errorSoft,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 18),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: AppColors.error,
            ),
            const SizedBox(width: 6),
            Text(
              'Delete',
              style: theme.textTheme.labelLarge?.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      onDismissed: (_) => service.removeEntry(entry.day),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            const EditorialIconBadge(
              icon: Icons.calendar_today_rounded,
              accent: AppColors.water,
              backgroundColor: AppColors.waterSoft,
              size: 32,
              iconSize: 15,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                formatDate(entry.date, full: true),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (deltaLabel != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  deltaLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Text(
              _kg(entry.kg),
              style: theme.textTheme.titleMedium?.copyWith(
                fontFamily: AppColors.fontDisplay,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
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
    final reduceMotion = AppMotion.reduceMotion(context);
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : AppMotion.medium,
        reverseDuration: reduceMotion ? Duration.zero : AppMotion.short,
        curve: AppMotion.standard,
        reverseCurve: AppMotion.exit,
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setState) {
          final theme = Theme.of(sheetContext);
          final border = OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.border),
          );
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                0,
                24,
                24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Add weight',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontFamily: AppColors.fontDisplay,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: EditorialCapsulePill(
                        icon: Icons.calendar_today_rounded,
                        accent: AppColors.water,
                        label: formatDate(day, full: true),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: sheetContext,
                            initialDate: day,
                            firstDate: DateTime(2000),
                            lastDate: now,
                          );
                          if (picked != null) setState(() => day = picked);
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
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
                        filled: true,
                        fillColor: AppColors.surface,
                        border: border,
                        enabledBorder: border,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TactileScale(
                            child: FilledButton(
                              onPressed: () async {
                                final e = await service.addEntry(
                                  day,
                                  _parseNumber(field.text),
                                );
                                if (e == null) {
                                  if (sheetContext.mounted) {
                                    Navigator.of(sheetContext).pop();
                                  }
                                } else {
                                  setState(() => error = e);
                                }
                              },
                              child: const Text('Save'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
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
    final reduceMotion = AppMotion.reduceMotion(context);
    String? heightError;
    String? targetError;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: AnimationStyle(
        duration: reduceMotion ? Duration.zero : AppMotion.medium,
        reverseDuration: reduceMotion ? Duration.zero : AppMotion.short,
        curve: AppMotion.standard,
        reverseCurve: AppMotion.exit,
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setState) {
          final theme = Theme.of(sheetContext);
          final border = OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.border),
          );
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                0,
                24,
                24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Height & target',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontFamily: AppColors.fontDisplay,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: height,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Height',
                        suffixText: 'cm',
                        errorText: heightError,
                        filled: true,
                        fillColor: AppColors.surface,
                        border: border,
                        enabledBorder: border,
                      ),
                    ),
                    const SizedBox(height: 12),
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
                        filled: true,
                        fillColor: AppColors.surface,
                        border: border,
                        enabledBorder: border,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TactileScale(
                            child: FilledButton(
                              onPressed: () async {
                                final h = await service.setHeight(
                                  _parseNumber(height.text),
                                );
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
                                if (h == null &&
                                    t == null &&
                                    sheetContext.mounted) {
                                  Navigator.of(sheetContext).pop();
                                }
                              },
                              child: const Text('Save'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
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
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return EditorialCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const EditorialIconBadge(
                icon: Icons.straighten_rounded,
                accent: AppColors.water,
                backgroundColor: AppColors.waterSoft,
              ),
              const SizedBox(width: 12),
              Expanded(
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
                    const SizedBox(height: 2),
                    Text(
                      'Used only to check that a target weight is within a '
                      'healthy range.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _field,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Height',
              suffixText: 'cm',
              errorText: _error,
              filled: true,
              fillColor: AppColors.surfaceElevated,
              border: border,
              enabledBorder: border,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: TactileScale(
              child: FilledButton(
                onPressed: () async {
                  final e = await widget.service.setHeight(
                    _parseNumber(_field.text),
                  );
                  if (mounted) setState(() => _error = e);
                },
                child: const Text('Save height'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Smooth Withings-style cubic Bezier weight curve with soft cerulean area
/// wash, subtle horizontal gridlines, dashed target line, and jewel endpoint.
class _WeightChart extends CustomPainter {
  _WeightChart({
    required this.entries,
    required this.target,
    this.progress = 1.0,
  });

  final List<WeightEntry> entries;
  final double? target;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final shown = entries.length > 30
        ? entries.sublist(entries.length - 30)
        : entries;
    if (shown.isEmpty) return;

    final values = [for (final e in shown) e.kg, ?target];
    var lo = values.reduce(math.min);
    var hi = values.reduce(math.max);
    if (hi - lo < 1.6) {
      lo -= 0.8;
      hi += 0.8;
    } else {
      final pad = (hi - lo) * 0.14;
      lo -= pad;
      hi += pad;
    }

    const padX = 6.0;
    const padTop = 8.0;
    const padBottom = 10.0;
    final drawW = size.width - padX * 2;
    final drawH = size.height - padTop - padBottom;

    double y(double kg) => padTop + drawH * (1.0 - (kg - lo) / (hi - lo));
    double x(int i) =>
        shown.length == 1 ? padX : padX + (i / (shown.length - 1)) * drawW;

    // Subtle horizontal guide lines
    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    for (final frac in const [0.0, 0.5, 1.0]) {
      final gy = padTop + drawH * frac;
      canvas.drawLine(Offset(0, gy), Offset(size.width, gy), gridPaint);
    }

    // Dashed target line
    final t = target;
    if (t != null) {
      final ty = y(t);
      final dash = Paint()
        ..color = AppColors.accentWarm.withValues(alpha: 0.72)
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round;
      for (var dx = 0.0; dx < size.width; dx += 8) {
        canvas.drawLine(
          Offset(dx, ty),
          Offset(math.min(dx + 4.5, size.width), ty),
          dash,
        );
      }
    }

    final points = <Offset>[
      for (var i = 0; i < shown.length; i++) Offset(x(i), y(shown[i].kg)),
    ];

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    //Progressive horizontal reveal during entrance
    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(0, 0, size.width * progress.clamp(0.0, 1.0), size.height),
    );

    final fillPath = Path.from(path)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.water.withValues(alpha: 0.22),
            AppColors.water.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.waterDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (var i = 0; i < points.length; i++) {
      final isLatest = i == points.length - 1;
      if (isLatest) {
        canvas.drawCircle(
          points[i],
          7.0,
          Paint()..color = AppColors.water.withValues(alpha: 0.20),
        );
        canvas.drawCircle(points[i], 4.4, Paint()..color = AppColors.waterDeep);
        canvas.drawCircle(points[i], 1.9, Paint()..color = AppColors.surface);
      } else if (points.length <= 14) {
        canvas.drawCircle(points[i], 2.8, Paint()..color = AppColors.water);
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_WeightChart old) =>
      old.entries != entries ||
      old.target != target ||
      old.progress != progress;
}
