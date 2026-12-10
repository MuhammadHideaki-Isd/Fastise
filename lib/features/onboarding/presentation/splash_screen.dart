import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../shared/widgets/ambient_canvas.dart';
import '../../../shared/widgets/fastise_logo_mark.dart';

/// Branded launch screen in the Bone & Forest design language.
/// Displays an animated logo mark framed by a blooming bokeh constellation
/// halo before handing off to onboarding or the main dashboard.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<double> _sweep;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.7, curve: Curves.easeOut),
    );
    _scale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOutCubic),
      ),
    );
    _sweep = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.12, 1.0, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AmbientBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 20,
                ),
                child: Column(
                  children: [
                    const Spacer(),
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        return FadeTransition(
                          opacity: _fade,
                          child: ScaleTransition(
                            scale: _scale,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox.square(
                                  dimension: 132,
                                  child: CustomPaint(
                                    painter: _SplashConstellationHaloPainter(
                                      bloom: _sweep.value,
                                    ),
                                    child: Center(
                                      child: FastiseLogoMark(
                                        size: 86,
                                        sweepProgress: _sweep.value,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Fastise',
                                  style: textTheme.headlineLarge?.copyWith(
                                    fontFamily: AppColors.fontDisplay,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.9,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Fasting timer and log',
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const Spacer(),
                    Text(
                      'Stored only on this device. No account.',
                      textAlign: TextAlign.center,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashConstellationHaloPainter extends CustomPainter {
  const _SplashConstellationHaloPainter({required this.bloom});

  final double bloom;

  @override
  void paint(Canvas canvas, Size size) {
    final p = bloom.clamp(0.0, 1.0);
    if (p <= 0.01) return;
    final center = size.center(Offset.zero);
    const count = 24;
    for (var i = 0; i < count; i++) {
      final norm = i / count;
      final local = ((p - norm * 0.25) / 0.75).clamp(0.0, 1.0);
      if (local <= 0.01) continue;
      final angle = -math.pi / 2 + norm * 2 * math.pi + (1.0 - local) * 0.18;
      final radius = (i.isEven ? 55.0 : 62.5) * (0.82 + 0.18 * local);
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      final dotR = (i % 3 == 0 ? 3.2 : 2.2) * local;
      final color = switch (i % 4) {
        0 => AppColors.primary,
        1 => AppColors.accentWarm,
        2 => AppColors.water,
        _ => AppColors.borderHighlight,
      };
      canvas.drawCircle(
        pos,
        dotR,
        Paint()..color = color.withValues(alpha: 0.48 * local),
      );
    }
  }

  @override
  bool shouldRepaint(_SplashConstellationHaloPainter old) => old.bloom != bloom;
}
