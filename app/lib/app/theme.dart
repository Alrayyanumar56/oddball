import 'package:flutter/material.dart';

/// Oddball's look: bold print on dark paper. Near-black page, heavy off-white type,
/// highlighter yellow behind the things that matter (secrets, the main action), and a
/// red-orange stamp for danger and the odd one out. Read from arm's length across a
/// table, so contrast is high and type is big. Flat colour only: no gradients, no glows.
class AppColors {
  // The page
  static const background = Color(0xFF16161A); // dark paper
  static const surface = Color(0xFF222228); // a card on the page
  static const surfaceHigh = Color(0xFF2D2D35);
  static const outline = Color(0xFF3E3E49);
  static const pocket = Color(0xFF0E0E11); // the dark well a secret sits in

  // The inks. Highlighter leads; the stamp is for poison, wrong answers and leaving.
  static const primary = Color(0xFFFFE14D); // highlighter
  static const onPrimary = Color(0xFF121212);
  static const stamp = Color(0xFFFF4A1C); // red-orange stamp
  static const queen = stamp; // kept for the logo and avatars
  static const danger = stamp;
  static const ivory = Color(0xFFF4F1EA);
  static const coinBlack = Color(0xFF121212);
  static const chalk = Color(0xFF5AB0FF);
  static const blue = chalk;
  static const teal = chalk; // kept for older call sites
  static const success = Color(0xFF5EDB8A);
  static const pink = Color(0xFFFF6FB1);
  static const orange = Color(0xFFFF9A3C);
  static const lilac = Color(0xFFB79CFF);

  // Ink
  static const text = ivory;
  static const muted = Color(0xFFA19FA8);
  static const stickerEdge = Color(0xFF0A0A0C); // dark outline around reveal text

  /// One colour per seat.
  static const players = [primary, stamp, chalk, success, pink, ivory];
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
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(fontFamily: AppTheme.font, fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
      ),
      popupMenuTheme: const PopupMenuThemeData(color: AppColors.surfaceHigh),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(fontFamily: AppTheme.font, fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      dividerColor: AppColors.outline,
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
