import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../fasting/application/fasting_scope.dart';
import '../../fasting/domain/fasting_stats.dart';
import '../../fasting/presentation/plan_selection_screen.dart';
import '../../fasting/domain/fasting_session.dart';
import '../../fasting/presentation/session_details.dart';
import 'widgets/fasting_hero_card.dart';
import 'widgets/ramadan_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onProfileTap, this.onProgressTap});

  final VoidCallback onProfileTap;
  final VoidCallback? onProgressTap;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openPlanSelection() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PlanSelectionScreen()),
    );
    if (mounted &&
        _scrollController.hasClients &&
        _scrollController.offset > 0) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = FastingScope.of(context);
    final plan = controller.selectedPlan;
    final recent = controller.sessions.take(3).toList();
    final now = controller.now();
    final weekStart = startOfWeek(now);
    final weekSessions = sessionsSince(controller.sessions, weekStart);
    final weekStats = statsFor(weekSessions);
    final dateText = formatDate(now, full: true);

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dateText,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            controller.isFasting ? 'Fasting' : 'Not fasting',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontFamily: AppColors.fontDisplay,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.outlined(
                      tooltip: 'Open profile',
                      onPressed: widget.onProfileTap,
                      icon: const Icon(Icons.person_outline_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const FastingHeroCard(),
                const RamadanCard(),
                const SizedBox(height: 14),
                _SummaryCard(
                  planName: plan.name,
                  average: weekStats.average,
                  onPlanTap: _openPlanSelection,
                  onWeekTap: widget.onProgressTap,
                ),
                const SizedBox(height: 14),
                _WeekCard(
                  now: now,
                  weekStart: weekStart,
                  sessions: controller.sessions,
                  running: controller.isFasting,
                  weekFasts: weekStats.count,
                  totalHours: weekStats.total.inMinutes / 60,
                  onDetails: widget.onProgressTap,
                ),
                const SizedBox(height: 22),
                Text(
                  'Recent',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontFamily: AppColors.fontDisplay,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                if (recent.isEmpty)
                  EmptyState(
                    icon: Icons.history_rounded,
                    title: 'No sessions yet',
                    message: controller.isFasting
                        ? 'When you end this fast, it is listed here with its '
                              'start and end time.'
                        : 'Start a fast when it begins and end it when you '
                              'eat. Each finished fast is listed here.',
                    actionLabel: controller.isFasting
                        ? null
                        : 'Start your first fast',
                    onAction: controller.isFasting
                        ? null
                        : controller.startFasting,
                  )
                else
                  _RecentList(sessions: recent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Plan and this week's count, flat, below the dominant timer card.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.planName,
    required this.average,
    required this.onPlanTap,
    required this.onWeekTap,
  });

  final String planName;
  final Duration? average;
  final VoidCallback onPlanTap;
  final VoidCallback? onWeekTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget half(String label, String value, VoidCallback? onTap) => Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
          child: Row(
            children: [
              Expanded(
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
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: [
            half('Plan', planName, onPlanTap),
            const VerticalDivider(width: 1, indent: 14, endIndent: 14),
            half(
              'Average this week',
              average == null ? '—' : formatDuration(average!),
              onWeekTap,
            ),
          ],
        ),
      ),
    );
  }
}

/// Mon–Sun: a green check for a day with a finished fast, a green ring for
/// today's running one, a plain dot for no session.
class _WeekCard extends StatelessWidget {
  const _WeekCard({
    required this.now,
    required this.weekStart,
    required this.sessions,
    required this.running,
    required this.weekFasts,
    required this.totalHours,
    required this.onDetails,
  });

  final DateTime now;
  final DateTime weekStart;
  final List<FastingSession> sessions;
  final bool running;
  final int weekFasts;
  final double totalHours;
  final VoidCallback? onDetails;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: Text(
                      'This week',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontFamily: AppColors.fontDisplay,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (onDetails != null)
                  TextButton(
                    onPressed: onDetails,
                    child: const Text('Details'),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 2, right: 8, bottom: 12),
              child: Text(
                '${weekFasts == 1 ? '1 fast' : '$weekFasts fasts'} · '
                '${totalHours.toStringAsFixed(1)} h total',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++) Expanded(child: _day(theme, i)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _day(ThemeData theme, int i) {
    final day = DateTime(weekStart.year, weekStart.month, weekStart.day + i);
    final isToday = isSameDay(day, now);
    final done = sessions.any((s) => isSameDay(s.startAt, day));
    final runningToday = isToday && running;
    final Widget mark;
    if (done && !runningToday) {
      mark = Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.check_rounded,
          size: 16,
          color: AppColors.onPrimary,
        ),
      );
    } else if (runningToday) {
      mark = Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 2),
        ),
      );
    } else {
      mark = Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          shape: BoxShape.circle,
          // Today without a session: a thin ring so it reads on its pill.
          border: isToday ? Border.all(color: AppColors.borderHighlight) : null,
        ),
      );
    }
    return Semantics(
      label: done
          ? 'Fasted'
          : runningToday
          ? 'Fasting now'
          : 'No fast',
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isToday ? AppColors.primarySoft : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            mark,
            const SizedBox(height: 8),
            Text(
              _letters[i],
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                color: isToday
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The last few fasts as plain rows (History keeps the full tiles).
class _RecentList extends StatelessWidget {
  const _RecentList({required this.sessions});

  final List<FastingSession> sessions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < sessions.length; i++) ...[
            if (i > 0) const Divider(indent: 18, endIndent: 18),
            InkWell(
              onTap: () => showSessionDetailSheet(context, sessions[i]),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatDate(sessions[i].startAt),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${formatTime(sessions[i].startAt)} → '
                            '${formatTime(sessions[i].endAt ?? sessions[i].startAt)}'
                            '${sessions[i].edited ? ' · edited' : ''}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatDuration(sessions[i].actualDuration),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontFamily: AppColors.fontDisplay,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
