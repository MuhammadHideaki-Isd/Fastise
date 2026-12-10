import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/ambient_canvas.dart';
import '../../../shared/widgets/editorial_surfaces.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../application/fasting_scope.dart';
import '../domain/fasting_session.dart';

/// Corrects the start (and, for a finished fast, the end) of a session.
/// Pass null to edit the running session.
class EditSessionScreen extends StatefulWidget {
  const EditSessionScreen({super.key, this.session});

  /// The completed session to edit; null edits the running one.
  final FastingSession? session;

  @override
  State<EditSessionScreen> createState() => _EditSessionScreenState();
}

class _EditSessionScreenState extends State<EditSessionScreen> {
  DateTime? _start;
  DateTime? _end;

  bool get _isRunning => widget.session == null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final source = widget.session ?? FastingScope.of(context).activeSession;
    _start ??= source?.startAt;
    _end ??= source?.endAt;
  }

  Future<void> _pick({required bool isStart}) async {
    final current = (isStart ? _start : _end)!;
    final now = FastingScope.of(context).now();
    final date = await showDatePicker(
      context: context,
      initialDate: current.isAfter(now) ? now : current,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() => isStart ? _start = picked : _end = picked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = FastingScope.of(context);
    final start = _start;
    if (start == null) return const SizedBox.shrink();
    final end = _end;
    final now = controller.now();
    final error = controller.validateEdit(
      sessionId: widget.session?.id,
      start: start,
      end: end,
    );
    final duration = (end ?? now).difference(start);

    void save() {
      final result = _isRunning
          ? controller.editActiveStart(start)
          : controller.editSession(widget.session!.id, start, end!);
      if (result == null) Navigator.of(context).pop();
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Edit times'),
      ),
      body: AmbientBackdrop(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      children: [
                        Text(
                          _isRunning
                              ? 'Correct the start'
                              : 'Correct the times',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontFamily: AppColors.fontDisplay,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isRunning
                              ? 'Use this if your fast began earlier or later '
                                    'than when you tapped Start. The target end '
                                    'moves with it.'
                              : 'Use this if you started or ended at a '
                                    'different time than you tapped. The '
                                    'session is marked “edited” in History.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.48,
                          ),
                        ),
                        const SizedBox(height: 20),
                        StaggeredEntrance(
                          child: EditorialCard(
                            child: Column(
                              children: [
                                _TimeRow(
                                  icon: Icons.play_arrow_rounded,
                                  accent: AppColors.primary,
                                  accentSoft: AppColors.primarySoft,
                                  label: 'Started',
                                  value: start,
                                  onTap: () => _pick(isStart: true),
                                ),
                                if (!_isRunning && end != null) ...[
                                  const Divider(indent: 62, endIndent: 18),
                                  _TimeRow(
                                    icon: Icons.flag_rounded,
                                    accent: AppColors.accentWarm,
                                    accentSoft: AppColors.accentWarmSoft,
                                    label: 'Ended',
                                    value: end,
                                    onTap: () => _pick(isStart: false),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        StaggeredEntrance(
                          index: 1,
                          child: EditorialCard(
                            radius: 18,
                            showShadow: false,
                            backgroundColor: error == null
                                ? AppColors.primarySoft
                                : AppColors.errorSoft,
                            borderColor: error == null
                                ? AppColors.primary.withValues(alpha: 0.28)
                                : AppColors.error.withValues(alpha: 0.35),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 13,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  error == null
                                      ? Icons.timelapse_rounded
                                      : Icons.error_outline_rounded,
                                  size: 18,
                                  color: error == null
                                      ? AppColors.primary
                                      : AppColors.error,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    error?.message ??
                                        '${_isRunning ? 'Fasting so far' : 'Duration'}: '
                                            '${formatDuration(duration.isNegative ? Duration.zero : duration)}',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: error == null
                                          ? AppColors.primaryDark
                                          : AppColors.error,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: TactileScale(
                        enabled: error == null,
                        child: FilledButton(
                          onPressed: error == null ? save : null,
                          child: const Text('Save times'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.icon,
    required this.accent,
    required this.accentSoft,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final Color accentSoft;
  final String label;
  final DateTime value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            EditorialIconBadge(
              icon: icon,
              accent: accent,
              backgroundColor: accentSoft,
              size: 34,
              iconSize: 17,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Flexible(
              child: Text(
                '${formatDate(value)} · ${formatTime(value)}',
                textAlign: TextAlign.end,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFamily: AppColors.fontDisplay,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.edit_outlined,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
