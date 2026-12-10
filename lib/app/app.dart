import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../features/fasting/application/fasting_controller.dart';
import '../features/fasting/application/fasting_scope.dart';
import '../features/fasting/presentation/session_summary_screen.dart';
import '../features/history/presentation/history_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/onboarding/presentation/splash_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/progress/presentation/progress_screen.dart';
import '../features/widget/data/home_widget_sync.dart';
import '../shared/widgets/ambient_canvas.dart';
import '../shared/widgets/confirmation_dialog.dart';
import '../shared/widgets/motion_primitives.dart';
import 'theme/app_colors.dart';
import 'theme/app_motion.dart';
import 'theme/app_page_route.dart';
import 'theme/app_theme.dart';
import '../features/autostart/application/auto_start_service.dart';
import '../features/insights/application/insights_service.dart';
import '../features/notifications/application/reminder_service.dart';
import '../features/ramadan/application/ramadan_service.dart';

class FastiseApp extends StatefulWidget {
  const FastiseApp({
    super.key,
    required this.controller,
    this.showLaunchFlow = false,
    this.enableAmbientLoop = false,
    this.splashDuration = const Duration(milliseconds: 1350),
    this.widgetSync,
    this.reminders,
    this.autoStart,
    this.ramadan,
    this.insights,
  });

  final FastingController controller;

  /// Enables the branded splash screen and first-time user guide on startup.
  /// Left false by default so widget tests targeting dashboard flows directly
  /// remain fast and deterministic.
  final bool showLaunchFlow;

  /// Enables continuous subtle bokeh/aura ambient motion in live app sessions.
  final bool enableAmbientLoop;
  final Duration splashDuration;
  final HomeWidgetSync? widgetSync;
  final ReminderService? reminders;
  final AutoStartService? autoStart;
  final RamadanService? ramadan;
  final InsightsService? insights;

  @override
  State<FastiseApp> createState() => _FastiseAppState();
}

class _FastiseAppState extends State<FastiseApp> with WidgetsBindingObserver {
  HomeWidgetSync get _sync => widget.widgetSync ?? HomeWidgetSync.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_onControllerChanged);
    unawaited(_sync.sync(widget.controller));
  }

  @override
  void didUpdateWidget(covariant FastiseApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      unawaited(_sync.sync(widget.controller));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_sync.sync(widget.controller));
    }
  }

  void _onControllerChanged() {
    unawaited(_sync.sync(widget.controller));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AmbientMotionScope(
      enabled: widget.enableAmbientLoop,
      child: FastingScope(
        controller: widget.controller,
        child: MaterialApp(
          title: 'Fastise',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          themeMode: ThemeMode.light,
          home: widget.showLaunchFlow
              ? _LaunchCoordinator(
                  controller: widget.controller,
                  splashDuration: widget.splashDuration,
                )
              : const AppShell(),
        ),
      ),
    );
    Widget scoped = app;
    final reminders = widget.reminders;
    if (reminders != null) {
      scoped = ReminderScope(service: reminders, child: scoped);
    }
    final autoStart = widget.autoStart;
    if (autoStart != null) {
      scoped = AutoStartScope(service: autoStart, child: scoped);
    }
    final ramadan = widget.ramadan;
    if (ramadan != null) {
      scoped = RamadanScope(service: ramadan, child: scoped);
    }
    final insights = widget.insights;
    if (insights != null) {
      scoped = InsightsScope(service: insights, child: scoped);
    }
    return scoped;
  }
}

class _LaunchCoordinator extends StatefulWidget {
  const _LaunchCoordinator({
    required this.controller,
    required this.splashDuration,
  });

  final FastingController controller;
  final Duration splashDuration;

  @override
  State<_LaunchCoordinator> createState() => _LaunchCoordinatorState();
}

class _LaunchCoordinatorState extends State<_LaunchCoordinator> {
  Timer? _splashTimer;
  bool _showingSplash = true;
  bool _showingOnboarding = false;

  @override
  void initState() {
    super.initState();
    _splashTimer = Timer(widget.splashDuration, _finishSplash);
  }

  void _finishSplash() {
    if (!mounted) return;
    setState(() {
      _showingSplash = false;
      _showingOnboarding = !widget.controller.hasSeenOnboarding;
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget screen;
    if (_showingSplash) {
      screen = const SplashScreen(key: ValueKey('splash'));
    } else if (_showingOnboarding) {
      screen = OnboardingScreen(
        key: const ValueKey('onboarding'),
        onFinished: () => setState(() => _showingOnboarding = false),
      );
    } else {
      screen = const AppShell(key: ValueKey('app-shell'));
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyle,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: screen,
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late final AnimationController _tabController = AnimationController(
    vsync: this,
    duration: AppMotion.short,
    value: 1.0,
  );

  static const _homeIndex = 0;
  static const _progressIndex = 1;
  static const _historyIndex = 2;
  static const _profileIndex = 3;

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
    if (AppMotion.reduceMotion(context)) {
      _tabController.value = 1.0;
    } else {
      _tabController.forward(from: 0.0);
    }
  }

  Future<void> _onQuickActionTap(FastingController controller) async {
    if (_selectedIndex != _homeIndex) {
      _selectTab(_homeIndex);
    }
    if (!controller.isFasting) {
      controller.startFasting();
      return;
    }
    final confirmed = await showConfirmationDialog(
      context,
      title: 'End this fast?',
      message: controller.activeRunsTooLong
          ? 'This fast ran over 24 hours, so it is saved as 24 hours. '
                'You can correct the end time in History.'
          : 'Your session will be saved with its actual duration.',
      confirmLabel: 'End session',
      cancelLabel: 'Keep fasting',
    );
    if (!confirmed || !mounted) return;
    final done = controller.endFasting();
    if (done == null) return;
    await Navigator.of(context).push(
      AppPageRoute<void>(
        builder: (_) => SessionSummaryScreen(session: done),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = FastingScope.of(context);
    final isFasting = controller.isFasting;
    final reached =
        isFasting && controller.activeSession!.reachedTarget(controller.now());
    final screenWidth = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final showCompactCenter = screenWidth < 340 && textScale > 1.3;
    final centerSize = showCompactCenter ? 44.0 : 50.0;
    final ringAccent = reached ? AppColors.accentWarm : AppColors.primary;
    final mediumDuration = AppMotion.resolve(context, AppMotion.medium);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyle,
      child: Scaffold(
        body: AmbientBackdrop(
          child: AnimatedBuilder(
            animation: _tabController,
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                TickerMode(
                  enabled: _selectedIndex == _homeIndex,
                  child: HomeScreen(
                    onProfileTap: () => _selectTab(_profileIndex),
                    onProgressTap: () => _selectTab(_progressIndex),
                    onHistoryTap: () => _selectTab(_historyIndex),
                  ),
                ),
                const ProgressScreen(),
                const HistoryScreen(),
                const ProfileScreen(),
              ],
            ),
            builder: (context, child) {
              final t = AppMotion.standard.transform(
                _tabController.value.clamp(0.0, 1.0),
              );
              return Opacity(
                opacity: (0.78 + 0.22 * t).clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, 4.0 * (1.0 - t)),
                  child: Transform.scale(
                    scale: 0.992 + 0.008 * t,
                    child: child,
                  ),
                ),
              );
            },
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: SizedBox(
            height: 82,
            child: Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                // Curved bottom bar on a light surface
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.navBar,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      border: const Border(
                        top: BorderSide(color: AppColors.border),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.shadow,
                          blurRadius: 12,
                          offset: Offset(0, -2),
                        ),
                      ],
                    ),
                    child: Align(
                      heightFactor: 1,
                      alignment: Alignment.bottomCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: NavigationBar(
                          selectedIndex: _selectedIndex,
                          onDestinationSelected: _selectTab,
                          destinations: [
                            NavigationDestination(
                              icon: Badge(
                                isLabelVisible:
                                    isFasting && _selectedIndex != 0,
                                backgroundColor: AppColors.primary,
                                smallSize: 7,
                                child: const Icon(Icons.home_outlined),
                              ),
                              selectedIcon: const Icon(Icons.home_rounded),
                              label: 'Home',
                            ),
                            const NavigationDestination(
                              icon: Icon(Icons.insights_outlined),
                              selectedIcon: Icon(Icons.insights_rounded),
                              label: 'Progress',
                            ),
                            const NavigationDestination(
                              icon: Icon(Icons.history_outlined),
                              selectedIcon: Icon(Icons.history_rounded),
                              label: 'History',
                            ),
                            const NavigationDestination(
                              icon: Icon(Icons.person_outline_rounded),
                              selectedIcon: Icon(Icons.person_rounded),
                              label: 'Profile',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Signature raised circular ring button in the center
                Positioned(
                  top: 0,
                  child: Tooltip(
                    message: isFasting
                        ? 'Quick end fasting'
                        : 'Quick start fasting',
                    child: TactileScale(
                      pressedScale: 0.92,
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => _onQuickActionTap(controller),
                          child: Container(
                            width: centerSize + 8,
                            height: centerSize + 8,
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: AppColors.background,
                              shape: BoxShape.circle,
                            ),
                            child: AnimatedContainer(
                              duration: mediumDuration,
                              curve: AppMotion.standard,
                              width: centerSize,
                              height: centerSize,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isFasting
                                    ? AppColors.surfaceElevated
                                    : AppColors.background,
                                border: Border.all(
                                  color: ringAccent,
                                  width: isFasting ? 7.0 : 6.5,
                                ),
                                boxShadow: [
                                  const BoxShadow(
                                    color: AppColors.shadow,
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                  if (isFasting)
                                    BoxShadow(
                                      color: ringAccent.withValues(alpha: 0.24),
                                      blurRadius: 14,
                                      spreadRadius: 1,
                                    ),
                                ],
                              ),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  end: isFasting ? 1.0 : 0.0,
                                ),
                                duration: mediumDuration,
                                curve: AppMotion.gentleSpring,
                                builder: (context, morph, _) {
                                  final clamped = morph.clamp(0.0, 1.0);
                                  final pop =
                                      1.0 + 0.08 * math.sin(clamped * math.pi);
                                  return Transform.rotate(
                                    angle: morph * (math.pi / 2),
                                    child: Transform.scale(
                                      scale: pop,
                                      child: Icon(
                                        isFasting
                                            ? Icons.stop_rounded
                                            : Icons.add_rounded,
                                        size: showCompactCenter ? 22 : 26,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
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
    );
  }
}
