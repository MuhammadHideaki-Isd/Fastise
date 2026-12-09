import 'package:flutter/material.dart';

/// Bone & Forest palette (light):
/// bone-white canvas, forest green for fasting and primary actions,
/// ochre for the eating window only. Text is ink green, never grey.
/// Every text/background pair below is checked to WCAG AA (>= 4.5:1).
abstract final class AppColors {
  static const fontDisplay = 'Sora';
  static const fontBody = 'DMSans';

  // Surfaces: clean bone-white ("putih tulang") canvas with softly elevated
  // warm-porcelain cards and crisp borders so eyes stay relaxed without glare.
  static const background = Color(0xFFF9F7F2);
  static const surface = Color(0xFFFFFEFA);
  static const surfaceElevated = Color(0xFFFFFFFF);
  static const surfaceSubtle = Color(0xFFF2EFE8);

  // Fasting + primary action — forest green (6.1:1 on bone-white background).
  static const primary = Color(0xFF1F6B4F);
  static const primaryBright = primary;
  static const primaryDark = Color(0xFF185840);
  static const onPrimary = Color(0xFFF9F7F2);
  static const primarySoft = Color(0xFFE4ECE6);
  static const primaryMuted = Color(0xFFCEDBD1);

  // Eating window — ochre (5.1:1 on bone-white background). Use accentWarmDeep
  // for text on tinted fills, where plain ochre drops below 4.5:1.
  static const accentWarm = Color(0xFF8A6410);
  static const accentWarmDeep = Color(0xFF74540D);
  static const accentWarmSoft = Color(0xFFF8F3E6); // ochre text > 5.0:1
  static const onAccentWarm = Color(0xFFF9F7F2);

  // Hydration — calm clear-water cerulean blue (WCAG AA >= 5.0:1 on bone/white,
  // waterDeep 6.6:1 on waterSoft).
  static const water = Color(0xFF1B729F);
  static const waterDeep = Color(0xFF14597D);
  static const waterSoft = Color(0xFFE4F1F8);

  // Typography & borders — derived from ink green.
  static const textPrimary = Color(0xFF14302A); // 13.4:1
  static const textSecondary = Color(0xFF576962); // 5.5:1
  static const border = Color(0xFFE3E5DD);
  static const borderHighlight = Color(0xFFC2D1C4);

  // Ring track on the green timer card.
  static const ringTrack = Color(0xFF49856D);

  // Track behind the progress ring and empty bars.
  static const track = Color(0xFFE8E6DF);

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
