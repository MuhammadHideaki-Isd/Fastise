import 'dart:async';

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
import '../shared/widgets/confirmation_dialog.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

class FastiseApp extends StatefulWidget {
  const FastiseApp({
    super.key,
    required this.controller,
    this.showLaunchFlow = false,
    this.splashDuration = const Duration(milliseconds: 1350),
    this.widgetSync,
  });

  final FastingController controller;

  /// Enables the branded splash screen and first-time user guide on startup.
  /// Left false by default so widget tests targeting dashboard flows directly
  /// remain fast and deterministic.
  final bool showLaunchFlow;
  final Duration splashDuration;
  final HomeWidgetSync? widgetSync;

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
    return FastingScope(
      controller: widget.controller,
      child: MaterialApp(
        title: 'Fastise',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        home: widget.showLaunchFlow
            ? _LaunchCoordinator(
                controller: widget.controller,
                splashDuration: widget.splashDuration,
              )
            : const AppShell(),
      ),
    );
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
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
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
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 320),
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

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const _homeIndex = 0;
  static const _progressIndex = 1;
  static const _profileIndex = 3;

  Future<void> _onQuickActionTap(FastingController controller) async {
    unawaited(HapticFeedback.mediumImpact());
    if (_selectedIndex != _homeIndex) {
      setState(() => _selectedIndex = _homeIndex);
    }
    if (!controller.isFasting) {
      controller.startFasting();
      return;
    }
    final confirmed = await showConfirmationDialog(
      context,
      title: 'End this fast?',
      message: 'Your session will be saved with its actual duration.',
      confirmLabel: 'End session',
      cancelLabel: 'Keep fasting',
    );
    if (!confirmed || !mounted) return;
    final done = controller.endFasting();
    if (done == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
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
    final centerSize = showCompactCenter ? 44.0 : 52.0;
    final ringAccent = reached ? AppColors.accentWarm : AppColors.primary;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyle,
      child: Scaffold(
        body: IndexedStack(
          index: _selectedIndex,
          children: [
            HomeScreen(
              onProfileTap: () =>
                  setState(() => _selectedIndex = _profileIndex),
              onProgressTap: () =>
                  setState(() => _selectedIndex = _progressIndex),
            ),
            const ProgressScreen(),
            const HistoryScreen(),
            const ProfileScreen(),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: RepaintBoundary(
            child: SizedBox(
              height: 84,
              child: Stack(
                alignment: Alignment.bottomCenter,
                clipBehavior: Clip.none,
                children: [
                  // Sculpted bezier-cradle dock curving smoothly up around the center ring
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _SculptedDockPainter(
                        cradleRadius: (centerSize + 14) / 2,
                        topInset: 20,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Align(
                      heightFactor: 1,
                      alignment: Alignment.bottomCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: NavigationBar(
                          selectedIndex: _selectedIndex,
                          onDestinationSelected: (index) {
                            if (index != _selectedIndex) {
                              unawaited(HapticFeedback.selectionClick());
                              setState(() => _selectedIndex = index);
                            }
                          },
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
                  // Luminous raised chronograph ring button in the sculpted cradle
                  Positioned(
                    top: 1,
                    child: Tooltip(
                      message: isFasting
                          ? 'Quick end fasting'
                          : 'Quick start fasting',
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => _onQuickActionTap(controller),
                          child: Container(
                            width: centerSize,
                            height: centerSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  AppColors.surfaceElevated,
                                  AppColors.background,
                                ],
                              ),
                              border: Border.all(
                                color: ringAccent,
                                width: 6.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: ringAccent.withValues(alpha: 0.34),
                                  blurRadius: 18,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Icon(
                              isFasting
                                  ? Icons.stop_rounded
                                  : Icons.add_rounded,
                              size: showCompactCenter ? 22 : 25,
                              color: AppColors.textPrimary,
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
      ),
    );
  }
}

/// Draws the dark navigation dock with a smooth upward bezier cradle around
/// the center action button and a 1px specular top rim highlight.
class _SculptedDockPainter extends CustomPainter {
  const _SculptedDockPainter({
    required this.cradleRadius,
    required this.topInset,
  });

  final double cradleRadius;
  final double topInset;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final yBar = topInset;
    final shoulder = cradleRadius + 20;
    final peakY = 0.0;
    const cornerR = 24.0;

    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, yBar + cornerR)
      ..quadraticBezierTo(0, yBar, cornerR, yBar)
      ..lineTo(cx - shoulder, yBar)
      ..cubicTo(
        cx - shoulder * 0.52,
        yBar,
        cx - cradleRadius * 0.92,
        peakY,
        cx,
        peakY,
      )
      ..cubicTo(
        cx + cradleRadius * 0.92,
        peakY,
        cx + shoulder * 0.52,
        yBar,
        cx + shoulder,
        yBar,
      )
      ..lineTo(size.width - cornerR, yBar)
      ..quadraticBezierTo(size.width, yBar, size.width, yBar + cornerR)
      ..lineTo(size.width, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1E2320), Color(0xFF141715)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, fillPaint);

    // 1px specular top edge catchlight along the curve
    final rimPath = Path()
      ..moveTo(4, yBar + cornerR * 0.55)
      ..quadraticBezierTo(6, yBar, cornerR, yBar)
      ..lineTo(cx - shoulder, yBar)
      ..cubicTo(
        cx - shoulder * 0.52,
        yBar,
        cx - cradleRadius * 0.92,
        peakY,
        cx,
        peakY,
      )
      ..cubicTo(
        cx + cradleRadius * 0.92,
        peakY,
        cx + shoulder * 0.52,
        yBar,
        cx + shoulder,
        yBar,
      )
      ..lineTo(size.width - cornerR, yBar)
      ..quadraticBezierTo(
        size.width - 6,
        yBar,
        size.width - 4,
        yBar + cornerR * 0.55,
      );

    final rimPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          AppColors.border,
          AppColors.borderHighlight,
          AppColors.primary.withValues(alpha: 0.35),
          AppColors.borderHighlight,
          AppColors.border,
        ],
        stops: const [0.0, 0.32, 0.5, 0.68, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, yBar + cornerR))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawPath(rimPath, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _SculptedDockPainter oldDelegate) {
    return oldDelegate.cradleRadius != cradleRadius ||
        oldDelegate.topInset != topInset;
  }
}
