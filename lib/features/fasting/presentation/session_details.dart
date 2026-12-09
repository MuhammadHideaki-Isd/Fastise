import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../application/fasting_scope.dart';
import '../domain/fasting_session.dart';
import 'edit_session_screen.dart';

Future<void> showSessionDetailSheet(
  BuildContext context,
  FastingSession session,
) {
  final reduceMotion = AppMotion.reduceMotion(context);
  final controller = FastingScope.maybeOf(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    sheetAnimationStyle: AnimationStyle(
      duration: reduceMotion ? Duration.zero : AppMotion.medium,
      reverseDuration: reduceMotion ? Duration.zero : AppMotion.short,
      curve: AppMotion.standard,
      reverseCurve: AppMotion.exit,
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Session details',
                    style: Theme.of(sheetContext).textTheme.titleLarge
                        ?.copyWith(
                          fontFamily: AppColors.fontDisplay,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                if (controller != null)
                  TactileScale(
                    child: IconButton(
                      tooltip: 'Delete session',
                      onPressed: () async {
                        final confirmed = await showConfirmationDialog(
                          sheetContext,
                          title: 'Delete this session?',
                          message:
                              'This removes only this recorded fast from your history.',
                          confirmLabel: 'Delete',
                          isDestructive: true,
                        );
                        if (confirmed && sheetContext.mounted) {
                          controller.deleteSession(session.id);
                          Navigator.of(sheetContext).pop();
                        }
                      },
                      style: IconButton.styleFrom(
                        foregroundColor: AppColors.error,
                        backgroundColor: AppColors.errorSoft,
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            SessionDetails(session: session),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: TactileScale(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final navigator = Navigator.of(sheetContext);
                    navigator.pop();
                    navigator.push(
                      MaterialPageRoute<void>(
                        builder: (_) => EditSessionScreen(session: session),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit times'),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Neutral facts about a completed session (no success/failure labels).
class SessionDetails extends StatelessWidget {
  const SessionDetails({super.key, required this.session});

  final FastingSession session;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final start = session.startAt;
    final end = session.endAt ?? session.startAt;
    final actual = session.actualDuration;
    final duration = AppMotion.resolve(context, AppMotion.medium);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(
            begin: duration == Duration.zero ? 1.0 : 0.96,
            end: 1.0,
          ),
          duration: duration,
          curve: AppMotion.gentleSpring,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.32),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Duration',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.primaryBright,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    formatDuration(actual),
                    textAlign: TextAlign.end,
                    style: textTheme.titleLarge?.copyWith(
                      fontFamily: AppColors.fontDisplay,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        _Row('Plan', session.planNameSnapshot),
        const Divider(),
        _Row('Started', '${formatDate(start)} · ${formatTime(start)}'),
        const Divider(),
        _Row('Ended', '${formatDate(end)} · ${formatTime(end)}'),
        const Divider(),
        _Row('Planned target', formatDuration(session.plannedDuration)),
        if (session.edited) ...[
          const Divider(),
          const _Row('Times', 'Edited by hand'),
        ],
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textTheme.bodyMedium?.copyWith(
                fontFamily: AppColors.fontDisplay,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
