import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_motion.dart';
import '../../../shared/widgets/fastise_logo_mark.dart';
import '../../../shared/widgets/motion_primitives.dart';
import '../../fasting/application/fasting_scope.dart';
import '../../fasting/domain/fasting_plan.dart';
import '../../insights/application/insights_service.dart';
import '../../insights/domain/insights.dart';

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

  // Optional weight step (only when the insights service is available).
  bool _weightOn = false;
  final _height = TextEditingController();
  final _target = TextEditingController();
  String? _heightError;
  String? _targetError;

  static const _weightPage = 2;

  @override
  void dispose() {
    _pageController.dispose();
    _height.dispose();
    _target.dispose();
    super.dispose();
  }

  double? _num(String t) => double.tryParse(t.trim().replaceAll(',', '.'));

  /// Validates the weight step. Empty fields are fine: tracking just turns
  /// on without a height or target.
  bool _validateWeight() {
    String? h, t;
    final hasHeight = _height.text.trim().isNotEmpty;
    final hasTarget = _target.text.trim().isNotEmpty;
    if (hasHeight) h = validateHeight(_num(_height.text) ?? double.nan);
    if (hasTarget) {
      final height = _num(_height.text);
      if (!hasHeight) {
        h = 'Add your height to set a target.';
      } else if (h == null && height != null) {
        t = validateTarget(_num(_target.text) ?? double.nan, height);
      }
    }
    setState(() {
      _heightError = h;
      _targetError = t;
    });
    return h == null && t == null;
  }

  Future<void> _saveWeight(InsightsService insights) async {
    await insights.setWeightEnabled(true);
    final h = _num(_height.text);
    if (_height.text.trim().isNotEmpty && h != null)
      await insights.setHeight(h);
    final t = _num(_target.text);
    if (_target.text.trim().isNotEmpty && t != null)
      await insights.setTarget(t);
  }

  Future<void> _finish({required bool applyPlan}) async {
    final controller = FastingScope.of(context);
    final insights = InsightsScope.maybeOf(context);
    if (applyPlan && _weightOn && insights != null) {
      await _saveWeight(insights);
      if (!mounted) return;
    }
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

  void _next(int totalPages, bool hasWeight) {
    if (hasWeight && _page == _weightPage && _weightOn && !_validateWeight()) {
      return;
    }
    if (_page < totalPages - 1) {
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
    final hasWeight = InsightsScope.maybeOf(context) != null;
    final totalPages = hasWeight ? 4 : 3;
    final isLastPage = _page == totalPages - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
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
                      for (var i = 0; i < totalPages; i++) ...[
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOut,
                            height: 4.5,
                            decoration: BoxDecoration(
                              color: i <= _page
                                  ? AppColors.primary
                                  : AppColors.border,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        if (i != totalPages - 1) const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (index) => setState(() => _page = index),
                    children: [
                      _TimerGuideSlide(total: totalPages),
                      _InsightsPrivacySlide(total: totalPages),
                      if (hasWeight)
                        _WeightSetupSlide(
                          total: totalPages,
                          enabled: _weightOn,
                          onToggle: (v) => setState(() => _weightOn = v),
                          height: _height,
                          target: _target,
                          heightError: _heightError,
                          targetError: _targetError,
                        ),
                      _PlanSetupSlide(
                        total: totalPages,
                        selectedPlan: selectedPlan,
                        onSelect: (plan) => setState(() => _draftPlan = plan),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: TactileScale(
                          child: FilledButton(
                            onPressed: () => _next(totalPages, hasWeight),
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
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimerGuideSlide extends StatelessWidget {
  const _TimerGuideSlide({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: AppColors.borderHighlight),
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  Text(
                    'Step 1 of $total',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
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
                  Text(
                    '16:00:00',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontFamily: AppColors.fontDisplay,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                      fontFeatures: const [FontFeature.tabularFigures()],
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
  const _InsightsPrivacySlide({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: AppColors.borderHighlight),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Step 2 of $total',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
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
                                      ? AppColors.primarySoft
                                      : (i == 3
                                            ? AppColors.surface
                                            : AppColors.surfaceSubtle),
                                  border: Border.all(
                                    color: i <= 2
                                        ? AppColors.primary
                                        : (i == 3
                                              ? AppColors.primary
                                              : AppColors.border),
                                    width: 2,
                                  ),
                                ),
                                child: i <= 2
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 14,
                                        color: AppColors.primaryBright,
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
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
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
  const _PlanSetupSlide({
    required this.total,
    required this.selectedPlan,
    required this.onSelect,
  });

  final int total;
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
            child: Text(
              'Step $total of $total',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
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
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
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

class _WeightSetupSlide extends StatelessWidget {
  const _WeightSetupSlide({
    required this.total,
    required this.enabled,
    required this.onToggle,
    required this.height,
    required this.target,
    required this.heightError,
    required this.targetError,
  });

  final int total;
  final bool enabled;
  final ValueChanged<bool> onToggle;
  final TextEditingController height;
  final TextEditingController target;
  final String? heightError;
  final String? targetError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Step 3 of $total',
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Weight target (optional)',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontFamily: AppColors.fontDisplay,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Off by default. Skip this and you can turn it on later in '
            'Profile.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.48,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              value: enabled,
              onChanged: onToggle,
              title: const Text('Track weight'),
              subtitle: const Text('Stored only on this device.'),
            ),
          ),
          if (enabled) ...[
            const SizedBox(height: 12),
            TextField(
              controller: height,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Height (optional)',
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
                labelText: 'Target weight (optional)',
                suffixText: 'kg',
                errorText: targetError,
                errorMaxLines: 3,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'Fastise is a tracking tool, not medical advice. It does not '
                'give diet or weight advice. If you have a medical condition, '
                'are pregnant or breastfeeding, have a history of eating '
                'disorders, or are still growing, talk to a qualified '
                'healthcare professional first. Turning this on means you '
                'have read this.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ),
          ],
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

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: selected ? AppColors.surfaceElevated : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 1.5 : 1,
        ),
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
    );
  }
}

class _GuideTipRow extends StatelessWidget {
  const _GuideTipRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
