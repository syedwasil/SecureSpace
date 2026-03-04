import 'package:flutter/material.dart';

class AppColors {
  // Backgrounds - Modern Cyberpunk
  static const Color background = Color(0xFF000000);
  static const Color surface = Color(0xFF0A0A0A);
  static const Color surfaceVariant = Color(0xFF111111);
  static const Color card = Color(0xFF141414);

  // Accent - Neon Violet
  static const Color primary = Color(0xFFBC13FE);
  static const Color primaryLight = Color(0xFFD670FF);
  static const Color primaryDark = Color(0xFF8B00D1);
  static const Color primaryGlow = Color(0x66BC13FE);

  // Secondary accent - Cyan Glow
  static const Color secondary = Color(0xFF00E5FF);
  static const Color secondaryLight = Color(0xFF63F0FF);
  static const Color secondaryGlow = Color(0x6600E5FF);

  // Danger - Plasma Red
  static const Color danger = Color(0xFFFF2D55);
  static const Color dangerGlow = Color(0x66FF2D55);

  // Success - Emerald Neon
  static const Color success = Color(0xFF00FF9D);
  static const Color successGlow = Color(0x6600FF9D);

  // Warning - Cyber Orange
  static const Color warning = Color(0xFFFF9F0A);

  // Text
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB0B0B0);
  static const Color textHint = Color(0xFF666666);

  // Border
  static const Color border = Color(0xFF222222);
  static const Color borderLight = Color(0xFF333333);

  // Glass - Enhanced for Cyberpunk
  static const Color glassBackground = Color(0x26FFFFFF);
  static const Color glassBorder = Color(0x4DFFFFFF);

  // Gradient colors
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFBC13FE), Color(0xFF00E5FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient blackGradient = LinearGradient(
    colors: [Color(0xFF000000), Color(0xFF0A0A0A)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF000000), Color(0xFF050010)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF141414), Color(0xFF0A0A0A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
