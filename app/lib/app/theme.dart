import 'package:flutter/material.dart';

/// Oddball's look: a grape-coloured card table with sticker-bright labels, taken from the
/// short-form "guess the ___" videos the games come from. Everything is read from arm's length
/// across a table, so contrast is high and type is big.
class AppColors {
  // The table
  static const background = Color(0xFF1F1033); // grape felt
  static const surface = Color(0xFF2C1A47);
  static const surfaceHigh = Color(0xFF3A2559);
  static const outline = Color(0xFF4E3873);

  // The stickers. Yellow leads; the others are for players and outcomes.
  static const primary = Color(0xFFFFD84A); // sticker yellow
  static const onPrimary = Color(0xFF1F1033);
  static const blue = Color(0xFF4DB3FF);
  static const teal = blue; // kept for older call sites
  static const success = Color(0xFF5BE37D);
  static const pink = Color(0xFFFF6FA5);
  static const orange = Color(0xFFFF9F45);
  static const lilac = Color(0xFFB79CFF);
  static const danger = Color(0xFFFF5A6E);

  // Ink
  static const text = Color(0xFFFFF7EC); // warm white, kinder than pure white at night
  static const muted = Color(0xFFB3A4CC);
  static const stickerEdge = Color(0xFF120820); // the dark outline around sticker text

  /// One colour per seat, in the order players were added.
  static const players = [primary, blue, success, pink, orange, lilac];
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
  /// Bricolage Grotesque (SIL OFL), bundled in assets/fonts so it works offline.
  static const font = 'Bricolage';

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.teal,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.danger,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: Brightness.dark, fontFamily: AppTheme.font);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text).copyWith(
            displayLarge: const TextStyle(fontSize: 56, fontWeight: FontWeight.w800, height: 0.95, letterSpacing: -1.5),
            displayMedium: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, height: 1.0, letterSpacing: -1),
            headlineMedium: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -0.5),
            titleLarge: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            titleMedium: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            bodyLarge: const TextStyle(fontSize: 17, height: 1.4),
            bodyMedium: const TextStyle(fontSize: 15, height: 1.4, color: AppColors.muted),
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: AppTheme.font, fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text),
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
        contentTextStyle: TextStyle(fontFamily: AppTheme.font, color: AppColors.text, fontSize: 15),
        behavior: SnackBarBehavior.floating,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.onPrimary : AppColors.muted),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.surfaceHigh),
      ),
    );
  }
}
