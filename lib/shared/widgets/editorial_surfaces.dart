import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'motion_primitives.dart';

/// Shared Withings+ Editorial UI primitives in the Bone & Forest palette,
/// keeping every screen visually unified with HomeScreen.

/// Editorial display screen header (`displaySmall` Sora headline + optional
/// contextual pill on the right + calm secondary subtitle).
class EditorialScreenHeader extends StatelessWidget {
  const EditorialScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  maxLines: 1,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontFamily: AppColors.fontDisplay,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.9,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              Flexible(flex: 0, child: trailing!),
            ],
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}

/// Compact floating capsule pill used in headers and status rows.
class EditorialCapsulePill extends StatelessWidget {
  const EditorialCapsulePill({
    super.key,
    required this.label,
    this.icon,
    this.dotColor,
    this.accent = AppColors.primary,
    this.backgroundColor = AppColors.surface,
    this.borderColor = AppColors.border,
    this.textColor = AppColors.textPrimary,
    this.onTap,
  });

  final String label;
  final IconData? icon;
  final Color? dotColor;
  final Color accent;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pill = Container(
      constraints: const BoxConstraints(maxWidth: 180),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 6.5,
                height: 6.5,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ] else if (icon != null) ...[
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              maxLines: 1,
              style: theme.textTheme.labelMedium?.copyWith(
                fontFamily: AppColors.fontDisplay,
                color: textColor,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );

    if (onTap == null) return pill;
    return TactileScale(
      pressedScale: 0.94,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: pill,
        ),
      ),
    );
  }
}

/// Circular soft-tinted icon badge matching HomeScreen's metric & quick-action badges.
class EditorialIconBadge extends StatelessWidget {
  const EditorialIconBadge({
    super.key,
    required this.icon,
    this.accent = AppColors.primary,
    this.backgroundColor = AppColors.primarySoft,
    this.size = 36,
    this.iconSize = 18,
  });

  final IconData icon;
  final Color accent;
  final Color backgroundColor;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: accent),
    );
  }
}

/// Softly elevated porcelain card matching HomeScreen's metric card depth.
class EditorialCard extends StatelessWidget {
  const EditorialCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.radius = 22,
    this.backgroundColor = AppColors.surface,
    this.borderColor = AppColors.border,
    this.borderWidth = 1.0,
    this.showShadow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final double radius;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    Widget content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: showShadow
            ? const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: onTap != null ? InkWell(onTap: onTap, child: content) : content,
      ),
    );

    if (onTap == null) return card;
    return TactileScale(pressedScale: 0.985, child: card);
  }
}

/// Tactile navigation card row with circular icon badge, Sora title, subtitle,
/// and trailing chevron or status pill.
class EditorialNavTile extends StatelessWidget {
  const EditorialNavTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accent = AppColors.primary,
    this.accentSoft = AppColors.primarySoft,
    this.trailingBadge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color accent;
  final Color accentSoft;
  final Widget? trailingBadge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return EditorialCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          EditorialIconBadge(
            icon: icon,
            accent: accent,
            backgroundColor: accentSoft,
            size: 38,
            iconSize: 19,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFamily: AppColors.fontDisplay,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2.5),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.38,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (trailingBadge != null) ...[
            trailingBadge!,
            const SizedBox(width: 4),
          ],
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
            size: 20,
          ),
        ],
      ),
    );
  }
}
