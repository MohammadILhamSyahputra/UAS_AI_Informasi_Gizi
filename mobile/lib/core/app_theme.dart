import 'package:flutter/material.dart';

class VerdictPalette {
  const VerdictPalette({
    required this.background,
    required this.foreground,
    required this.border,
    required this.icon,
  });

  final Color background;
  final Color foreground;
  final Color border;
  final IconData icon;
}

class AppTheme {
  static const Color seedColor = Color(0xFF0F766E);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF6F8F7),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  static VerdictPalette verdictPalette(String verdictCode) {
    switch (verdictCode) {
      case 'baik_dikonsumsi':
        return const VerdictPalette(
          background: Color(0xFFECFDF5),
          foreground: Color(0xFF065F46),
          border: Color(0xFF6EE7B7),
          icon: Icons.verified_rounded,
        );
      case 'batasi_konsumsi':
        return const VerdictPalette(
          background: Color(0xFFFFFBEB),
          foreground: Color(0xFF92400E),
          border: Color(0xFFFCD34D),
          icon: Icons.warning_amber_rounded,
        );
      default:
        return const VerdictPalette(
          background: Color(0xFFFEF2F2),
          foreground: Color(0xFF991B1B),
          border: Color(0xFFFCA5A5),
          icon: Icons.dangerous_rounded,
        );
    }
  }
}
