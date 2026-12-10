import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/editorial_surfaces.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../../fasting/application/fasting_scope.dart';
import '../../fasting/domain/fasting_stats.dart';
import '../../fasting/presentation/session_history_tile.dart';

enum _Range { all, week }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  _Range _range = _Range.all;

  @override
  Widget build(BuildContext context) {
    final controller = FastingScope.of(context);
    final theme = Theme.of(context);
    final all = controller.sessions; // newest first
    final sessions = _range == _Range.week
        ? sessionsSince(all, startOfWeek(controller.now()))
        : all;
    final stats = statsFor(sessions);
    final metCount = sessions
        .where(
          (s) =>
              s.plannedDuration > Duration.zero &&
              s.actualDuration >= s.plannedDuration,
        )
        .length;

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
            children: [
              EditorialScreenHeader(
                title: 'History',
                subtitle: 'Tap any completed session to inspect or edit times.',
                trailing: sessions.isNotEmpty
                    ? EditorialCapsulePill(
                        dotColor: AppColors.primary,
                        label:
                            '${sessions.length} ${sessions.length == 1 ? 'session' : 'sessions'}',
                      )
                    : null,
              ),
              const SizedBox(height: 16),
              SegmentedButton<_Range>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: _Range.all, label: Text('All')),
                  ButtonSegment(value: _Range.week, label: Text('This week')),
                ],
                selected: {_range},
                onSelectionChanged: (s) => setState(() => _range = s.first),
              ),
              if (sessions.isNotEmpty) ...[
                const SizedBox(height: 14),
                StaggeredEntrance(
                  resetKey: _range,
                  child: EditorialCard(
                    backgroundColor: AppColors.primarySoft,
                    borderColor: AppColors.primary.withValues(alpha: 0.22),
                    showShadow: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceElevated,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.auto_graph_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            '${(stats.total.inMinutes / 60).toStringAsFixed(1)} h accumulated',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontFamily: AppColors.fontDisplay,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          flex: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$metCount/${sessions.length} goal',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (sessions.isEmpty)
                StaggeredEntrance(
                  resetKey: _range,
                  child: EmptyState(
                    icon: Icons.history_rounded,
                    title: all.isEmpty
                        ? 'No sessions yet'
                        : 'No sessions this week',
                    message: all.isEmpty
                        ? 'Completed fasts will appear here.'
                        : 'Switch to All to see earlier sessions.',
                  ),
                )
              else
                for (var i = 0; i < sessions.length; i++) ...[
                  if (i == 0 ||
                      !isSameDay(
                        sessions[i].startAt,
                        sessions[i - 1].startAt,
                      )) ...[
                    if (i != 0) const SizedBox(height: 16),
                    StaggeredEntrance(
                      resetKey: _range,
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.primarySoft,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Flexible(
                              child: Text(
                                formatDate(sessions[i].startAt, full: true),
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontFamily: AppColors.fontDisplay,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  StaggeredEntrance(
                    resetKey: _range,
                    index: i,
                    child: SessionHistoryTile(session: sessions[i]),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
      ),
    );
  }
}
