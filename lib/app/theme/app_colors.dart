import 'package:flutter/material.dart';

/// Bone & Forest palette (light):
/// bone-white canvas, forest green for fasting and primary actions,
/// ochre for the eating window only. Text is ink green, never grey.
/// Every text/background pair below is checked to WCAG AA (>= 4.5:1).
abstract final class AppColors {
  static const fontDisplay = 'Sora';
  static const fontBody = 'DMSans';

  // Surfaces: bone background, slightly lighter cards with a thin border.
  static const background = Color(0xFFF2EDE4);
  static const surface = Color(0xFFFAF7F1);
  static const surfaceElevated = Color(0xFFFDFBF7);
  static const surfaceSubtle = Color(0xFFECE8DF);

  // Fasting + primary action — forest green (5.5:1 on background).
  static const primary = Color(0xFF1F6B4F);
  static const primaryBright = primary;
  static const primaryDark = Color(0xFF185840);
  static const onPrimary = Color(0xFFF2EDE4);
  static const primarySoft = Color(0xFFE4E9E1);
  static const primaryMuted = Color(0xFFCEDBD1);

  // Eating window — ochre (4.6:1 on background). Use accentWarmDeep for
  // text on tinted fills, where plain ochre drops below 4.5:1.
  static const accentWarm = Color(0xFF8A6410);
  static const accentWarmDeep = Color(0xFF74540D);
  static const accentWarmSoft = Color(0xFFF6F2E9); // ochre text 4.8:1
  static const onAccentWarm = Color(0xFFF2EDE4);

  // Typography & borders — derived from ink green.
  static const textPrimary = Color(0xFF14302A); // 12.1:1
  static const textSecondary = Color(0xFF576962); // 5.0:1
  static const border = Color(0xFFD9DED5);
  static const borderHighlight = Color(0xFFB7C9BA);

  // Timeline track on the green timer card (bone fill on it: 3.7:1).
  static const timelineTrack = Color(0xFF49856D);

  // Track behind the progress ring and empty bars.
  static const track = Color(0xFFE2E4DB);

  // Bottom navigation bar fill.
  static const navBar = surface;

  // Status & destructive tokens.
  static const warning = accentWarm;
  static const warningSoft = accentWarmSoft;
  static const error = Color(0xFFB3261E);
  static const errorSoft = Color(0xFFF3E2DC);
  static const onError = Color(0xFFFAF7F1);

  // Soft shadow for raised elements (no glow).
  static const shadow = Color(0x1414302A);

  /// Opaque surface-blended tint (kept for existing callers).
  static Color surfaceTint(
    Color accent,
    double alpha, [
    Color base = surface,
  ]) => Color.alphaBlend(accent.withValues(alpha: alpha), base);
}
