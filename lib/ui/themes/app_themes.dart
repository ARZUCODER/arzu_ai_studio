import 'package:flutter/material.dart';

enum AppThemeMode { dark, aurora, sakura, gold, pixel }

class AppThemeColors {
  final String id;
  final String name;
  final String emoji;
  final String description;
  final Color bg;
  final Color surface;
  final Color surface2;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color primary;
  final Color primaryLight;
  final Color userBubble;
  final Color userBubbleBorder;
  final List<Color> gradient;
  final bool hasShimmer;
  final bool hasGlitter;

  const AppThemeColors({
    required this.id,
    required this.name,
    required this.emoji,
    required this.description,
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.primary,
    required this.primaryLight,
    required this.userBubble,
    required this.userBubbleBorder,
    required this.gradient,
    this.hasShimmer = false,
    this.hasGlitter = false,
  });

  ThemeData toMaterial() {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.dark(
        surface: surface,
        primary: primary,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: primary,
        selectionColor: primary.withValues(alpha: 0.3),
        selectionHandleColor: primary,
      ),
      useMaterial3: true,
    );
  }
}

class AppThemes {
  static const dark = AppThemeColors(
    id: 'dark',
    name: 'Dark',
    emoji: '🌑',
    description: 'Clean Google dark',
    bg: Color(0xFF0F1013),
    surface: Color(0xFF1A1B1E),
    surface2: Color(0xFF252628),
    border: Color(0xFF2E3035),
    textPrimary: Color(0xFFE8EAED),
    textSecondary: Color(0xFF9AA0A6),
    textTertiary: Color(0xFF5F6368),
    primary: Color(0xFF4285F4),
    primaryLight: Color(0xFFA8C7FA),
    userBubble: Color(0xFF1E2440),
    userBubbleBorder: Color(0xFF2A3860),
    gradient: [Color(0xFF4285F4), Color(0xFF8AB4F8)],
  );

  static const aurora = AppThemeColors(
    id: 'aurora',
    name: 'Aurora',
    emoji: '🌌',
    description: 'Cosmic purple',
    bg: Color(0xFF07080F),
    surface: Color(0xFF0E1025),
    surface2: Color(0xFF161830),
    border: Color(0xFF232540),
    textPrimary: Color(0xFFEEEEFF),
    textSecondary: Color(0xFF9090C4),
    textTertiary: Color(0xFF505080),
    primary: Color(0xFF7C6BFF),
    primaryLight: Color(0xFFBDB4FF),
    userBubble: Color(0xFF1A1535),
    userBubbleBorder: Color(0xFF2E2860),
    gradient: [Color(0xFF7C6BFF), Color(0xFFC084FC), Color(0xFF60A5FA)],
    hasShimmer: true,
  );

  static const sakura = AppThemeColors(
    id: 'sakura',
    name: 'Sakura',
    emoji: '🌸',
    description: 'Warm rose',
    bg: Color(0xFF100810),
    surface: Color(0xFF1E1020),
    surface2: Color(0xFF2A1828),
    border: Color(0xFF3E1E38),
    textPrimary: Color(0xFFFFECF5),
    textSecondary: Color(0xFFC090B0),
    textTertiary: Color(0xFF805070),
    primary: Color(0xFFE040A0),
    primaryLight: Color(0xFFF9A8D4),
    userBubble: Color(0xFF2A1030),
    userBubbleBorder: Color(0xFF4A1A40),
    gradient: [Color(0xFFE040A0), Color(0xFFF472B6), Color(0xFFFF8F69)],
    hasShimmer: true,
  );

  static const gold = AppThemeColors(
    id: 'gold',
    name: 'Gold',
    emoji: '✨',
    description: 'Luxury dark',
    bg: Color(0xFF080600),
    surface: Color(0xFF141000),
    surface2: Color(0xFF1E1800),
    border: Color(0xFF3A2A00),
    textPrimary: Color(0xFFFFF5DC),
    textSecondary: Color(0xFFC0A050),
    textTertiary: Color(0xFF806030),
    primary: Color(0xFFD4A017),
    primaryLight: Color(0xFFFFD700),
    userBubble: Color(0xFF1E1400),
    userBubbleBorder: Color(0xFF3A2400),
    gradient: [Color(0xFFD4A017), Color(0xFFFFD700), Color(0xFFFF8C00)],
    hasGlitter: true,
  );

  /// Google 4-color glitter theme — inspired by Google AI Studio
  static const pixel = AppThemeColors(
    id: 'pixel',
    name: 'Pixel',
    emoji: '🌈',
    description: 'Google glitter',
    bg: Color(0xFF08090C),
    surface: Color(0xFF111318),
    surface2: Color(0xFF191C22),
    border: Color(0xFF252830),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFADB5C8),
    textTertiary: Color(0xFF5A6070),
    primary: Color(0xFF4285F4),
    primaryLight: Color(0xFF8AB4F8),
    userBubble: Color(0xFF0D1530),
    userBubbleBorder: Color(0xFF162650),
    gradient: [
      Color(0xFF4285F4), // Google Blue
      Color(0xFFEA4335), // Google Red
      Color(0xFFFBBC05), // Google Yellow
      Color(0xFF34A853), // Google Green
    ],
    hasShimmer: true,
    hasGlitter: true,
  );

  static const all = [dark, aurora, sakura, gold, pixel];

  static AppThemeColors get(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.dark:
        return dark;
      case AppThemeMode.aurora:
        return aurora;
      case AppThemeMode.sakura:
        return sakura;
      case AppThemeMode.gold:
        return gold;
      case AppThemeMode.pixel:
        return pixel;
    }
  }

  static AppThemeMode modeFromId(String id) {
    return AppThemeMode.values.firstWhere(
      (m) => get(m).id == id,
      orElse: () => AppThemeMode.dark,
    );
  }
}
