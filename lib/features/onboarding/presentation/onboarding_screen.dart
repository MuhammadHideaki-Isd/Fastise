import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../shared/widgets/ambient_canvas.dart';
import '../../../shared/widgets/editorial_surfaces.dart';
import '../../../shared/widgets/fastise_logo_mark.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../../fasting/application/fasting_scope.dart';
import '../../fasting/domain/fasting_plan.dart';

/// Concise 3-step first-time user guide introducing Fastise's timestamp
/// timer, local-first privacy, and initial fasting schedule selection.
///
/// When [isReplay] is true (opened from Profile), finishing or skipping
/// closes the route without modifying or resetting existing session history.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.isReplay = false, this.onFinished});

  final bool isReplay;
  final VoidCallback? onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _page = 0;
  FastingPlan? _draftPlan;

  static const _totalPages = 3;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _finish({required bool applyPlan}) {
    final controller = FastingScope.of(context);
    if (applyPlan && _draftPlan != null) {
      controller.selectPlan(_draftPlan!);
    }
    if (!widget.isReplay) {
      controller.completeOnboarding();
    }
    if (widget.onFinished != null) {
      widget.onFinished!();
    } else if (widget.isReplay && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _next() {
    if (_page < _totalPages - 1) {
      final target = _page + 1;
      setState(() => _page = target);
      _pageController.animateToPage(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish(applyPlan: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = FastingScope.of(context);
    final selectedPlan = _draftPlan ?? controller.selectedPlan;
    final theme = Theme.of(context);
    final isLastPage = _page == _totalPages - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AmbientBackdrop(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
                    child: Row(
                      children: [
                        const FastiseLogoMark(size: 36),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Fastise Guide',
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontFamily: AppColors.fontDisplay,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _finish(applyPlan: false),
                          child: Text(widget.isReplay ? 'Close' : 'Skip'),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < _totalPages; i++) ...[
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOut,
                              height: 5,
                              decoration: BoxDecoration(
                                color: i <= _page
                                    ? AppColors.primary
                                    : AppColors.border,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          if (i != _totalPages - 1) const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      onPageChanged: (index) => setState(() => _page = index),
                      children: [
                        const _TimerGuideSlide(),
                        const _InsightsPrivacySlide(),
                        _PlanSetupSlide(
                          selectedPlan: selectedPlan,
                          onSelect: (plan) => setState(() => _draftPlan = plan),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                    child: SizedBox(
                      width: double.infinity,
                      child: TactileScale(
                        child: FilledButton(
                          onPressed: _next,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  isLastPage
                                      ? (widget.isReplay
                                            ? 'Done'
                                            : 'Start using Fastise')
                                      : 'Continue',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                isLastPage
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 19,
                              ),
                            ],
                          ),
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

class _TimerGuideSlide extends StatelessWidget {
  const _TimerGuideSlide();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EditorialCard(
            radius: 26,
            borderColor: AppColors.borderHighlight,
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Step 1 of 3',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: AppMotion.reduceMotion(context) ? 0.72 : 0.0,
                    end: 0.72,
                  ),
                  duration: AppMotion.resolve(context, AppMotion.long),
                  curve: AppMotion.standard,
                  builder: (context, sweep, _) =>
                      FastiseLogoMark(size: 86, sweepProgress: sweep),
                ),
                const SizedBox(height: 18),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '16:00:00',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontFamily: AppColors.fontDisplay,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Counts from your real start time',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Start a fast with one tap',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontFamily: AppColors.fontDisplay,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap Start Fasting when your fast begins. The timer counts from '
            'that moment, so it stays right even if you close the app.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.52,
            ),
          ),
          const SizedBox(height: 18),
          const _GuideTipRow(
            icon: Icons.play_circle_outline_rounded,
            title: 'One-tap session control',
            subtitle: 'Start, check remaining hours, and end when ready.',
          ),
          const SizedBox(height: 10),
          const _GuideTipRow(
            icon: Icons.flag_outlined,
            accent: AppColors.accentWarm,
            accentSoft: AppColors.accentWarmSoft,
            title: 'No auto-stop',
            subtitle:
                'At your target the ring changes color. You end the fast.',
          ),
        ],
      ),
    );
  }
}

class _InsightsPrivacySlide extends StatelessWidget {
  const _InsightsPrivacySlide();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EditorialCard(
            radius: 26,
            borderColor: AppColors.borderHighlight,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Step 2 of 3',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i],
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: i == 3
                                    ? AppColors.primaryBright
                                    : AppColors.textSecondary,
                                fontWeight: i == 3
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i <= 2
                                    ? AppColors.primary
                                    : (i == 3
                                          ? AppColors.primarySoft
                                          : AppColors.surfaceSubtle),
                                border: Border.all(
                                  color: i <= 3
                                      ? AppColors.primary
                                      : AppColors.border,
                                  width: 2,
                                ),
                              ),
                              child: i <= 2
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 14,
                                      color: AppColors.onPrimary,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Stored only on this device. No account.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Your week and history',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontFamily: AppColors.fontDisplay,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'The week strip, 7 and 30 day charts, and History are built from '
            'sessions you logged. No account, nothing leaves this device.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.52,
            ),
          ),
          const SizedBox(height: 18),
          const _GuideTipRow(
            icon: Icons.insights_rounded,
            title: 'Real numbers only',
            subtitle: 'Every chart and duration reflects sessions you logged.',
          ),
          const SizedBox(height: 10),
          const _GuideTipRow(
            icon: Icons.health_and_safety_outlined,
            accent: AppColors.accentWarm,
            accentSoft: AppColors.accentWarmSoft,
            title: 'Not medical advice',
            subtitle:
                'Fastise tracks schedules. Consult a clinician if unsure.',
          ),
        ],
      ),
    );
  }
}

class _PlanSetupSlide extends StatelessWidget {
  const _PlanSetupSlide({required this.selectedPlan, required this.onSelect});

  final FastingPlan selectedPlan;
  final ValueChanged<FastingPlan> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Step 3 of 3',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Pick a fasting plan',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontFamily: AppColors.fontDisplay,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'You can switch plans anytime from the Home dashboard or Profile.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.48,
            ),
          ),
          const SizedBox(height: 16),
          for (final plan in FastingPlan.presets) ...[
            _CompactPlanOption(
              plan: plan,
              selected: plan.id == selectedPlan.id,
              onTap: () => onSelect(plan),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          EditorialCard(
            radius: 18,
            showShadow: false,
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const EditorialIconBadge(
                  icon: Icons.info_outline_rounded,
                  accent: AppColors.accentWarm,
                  backgroundColor: AppColors.accentWarmSoft,
                  size: 30,
                  iconSize: 15,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Fastise is a personal tracking tool, not medical advice. '
                    'Choose a rhythm that feels safe and comfortable for you.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactPlanOption extends StatelessWidget {
  const _CompactPlanOption({
    required this.plan,
    required this.selected,
    required this.onTap,
  });

  final FastingPlan plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TactileScale(
      pressedScale: 0.985,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceElevated : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? AppColors.primary.withValues(alpha: 0.08)
                  : AppColors.shadow,
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              plan.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontFamily: AppColors.fontDisplay,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? AppColors.primaryBright
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${plan.fastingHours} h fasting · '
                              '${plan.eatingHours} h eating window',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      AnimatedContainer(
                        duration: AppMotion.resolve(context, AppMotion.short),
                        curve: AppMotion.standard,
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected
                              ? AppColors.primary
                              : Colors.transparent,
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.borderHighlight,
                            width: 2,
                          ),
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: AppColors.onPrimary,
                              )
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  AnimatedSplitBar(
                    primaryFlex: plan.fastingHours,
                    secondaryFlex: plan.eatingHours,
                    height: 5,
                    gap: 3,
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

class _GuideTipRow extends StatelessWidget {
  const _GuideTipRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.accent = AppColors.primary,
    this.accentSoft = AppColors.primarySoft,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final Color accentSoft;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return EditorialCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontFamily: AppColors.fontDisplay,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
