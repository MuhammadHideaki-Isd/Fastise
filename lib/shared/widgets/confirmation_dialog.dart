import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_motion.dart';
import 'motion_primitives.dart';

/// Returns true only when the user confirms; dismissing or cancelling is false.
Future<bool> showConfirmationDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool isDestructive = false,
}) async {
  final reduceMotion = AppMotion.reduceMotion(context);
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.textPrimary.withValues(alpha: 0.34),
    transitionDuration: reduceMotion ? Duration.zero : AppMotion.medium,
    pageBuilder: (dialogContext, _, _) {
      final textTheme = Theme.of(dialogContext).textTheme;
      return AlertDialog(
        title: Text(
          title,
          style: textTheme.titleLarge?.copyWith(
            fontFamily: AppColors.fontDisplay,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          message,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelLabel),
          ),
          TactileScale(
            child: FilledButton(
              style: isDestructive
                  ? FilledButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: AppColors.onError,
                      minimumSize: const Size(0, 46),
                    )
                  : FilledButton.styleFrom(minimumSize: const Size(0, 46)),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel),
            ),
          ),
        ],
      );
    },
    transitionBuilder: (context, animation, _, child) {
      if (reduceMotion) return child;
      final fade = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOut,
        reverseCurve: AppMotion.exit,
      );
      final scale = CurvedAnimation(
        parent: animation,
        curve: AppMotion.gentleSpring,
        reverseCurve: AppMotion.exit,
      );
      return FadeTransition(
        opacity: fade,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(scale),
          child: child,
        ),
      );
    },
  );
  return result ?? false;
}
