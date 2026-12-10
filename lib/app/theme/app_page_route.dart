import 'package:flutter/material.dart';

import 'app_motion.dart';

/// Cohesive editorial route transition (smooth horizontal glide + fade)
/// matching the Bone & Forest motion language while respecting Reduce Motion.
class AppPageRoute<T> extends PageRouteBuilder<T> {
  AppPageRoute({required WidgetBuilder builder, super.settings})
    : super(
        transitionDuration: AppMotion.medium,
        reverseTransitionDuration: AppMotion.short,
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (AppMotion.reduceMotion(context)) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: AppMotion.standard,
            reverseCurve: AppMotion.exit,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.035, 0.0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      );
}
