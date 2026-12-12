import 'package:flutter/material.dart';

/// One dark, high-contrast theme built to be read across a table.
class AppColors {
  static const background = Color(0xFF0E0F1A);
  static const surface = Color(0xFF191B2E);
  static const surfaceHigh = Color(0xFF24273F);
  static const outline = Color(0xFF34385A);
  static const primary = Color(0xFFFFC845); // marigold: the one strong accent
  static const onPrimary = Color(0xFF1A1300);
  static const teal = Color(0xFF4FD1C5);
  static const danger = Color(0xFFFF5C7A);
  static const success = Color(0xFF5BE49B);
  static const text = Color(0xFFF4F4F8);
  static const muted = Color(0xFF9A9CB8);
}

/// Motion values used everywhere (design-engineering rules: ease-out, short, interruptible).
class Motion {
  /// Strong ease-out, close to cubic-bezier(0.23, 1, 0.32, 1).
  static const Curve easeOut = Curves.easeOutQuint;
  static const Curve easeInOut = Curves.easeInOutCubic;
  static const Duration press = Duration(milliseconds: 140);
  static const Duration quick = Duration(milliseconds: 200);
  static const Duration reveal = Duration(milliseconds: 260);

  /// Count-ups are a rare celebration, so they may run longer.
  static const Duration countUp = Duration(milliseconds: 1400);

  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true ? Duration.zero : d;
}

class AppTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.teal,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.danger,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: Brightness.dark);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text).copyWith(
            displayLarge: const TextStyle(fontSize: 56, fontWeight: FontWeight.w900, height: 1.0, letterSpacing: -1),
            displayMedium: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, height: 1.05),
            headlineMedium: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.15),
            titleLarge: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            titleMedium: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            bodyLarge: const TextStyle(fontSize: 17, height: 1.4),
            bodyMedium: const TextStyle(fontSize: 15, height: 1.4, color: AppColors.muted),
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(20))),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceHigh,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger, width: 2),
        ),
        hintStyle: const TextStyle(color: AppColors.muted),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.surfaceHigh,
        contentTextStyle: TextStyle(color: AppColors.text, fontSize: 15),
        behavior: SnackBarBehavior.floating,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.onPrimary : AppColors.muted),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.surfaceHigh),
      ),
    );
  }
}
