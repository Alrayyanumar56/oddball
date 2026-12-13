import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Oddball's look (DESIGN.md, "cream + candy"): a warm cream page, white chunky cards,
/// deep-navy ink, and one saturated colour per game. Bright enough to say "party game",
/// calm enough to read across a table. Flat colour, solid offset shadows, no gradients.
class AppColors {
  /// Set from Settings before the app rebuilds (see SettingsController.setDarkMode).
  static bool dark = false;

  // The page
  static Color get background => dark ? const Color(0xFF17172B) : const Color(0xFFFFF6E9); // cream / deep navy
  static Color get surface => dark ? const Color(0xFF232339) : const Color(0xFFFFFFFF); // a card on the page
  static Color get surfaceHigh => dark ? const Color(0xFF2E2E49) : const Color(0xFFFBEBD3); // chips, unselected pills
  static Color get outline => dark ? const Color(0xFF41415F) : const Color(0xFFEADCC6); // hairline
  static Color get pocket => dark ? const Color(0xFF111122) : const Color(0xFFF3DFC2); // secret well, button lips

  // The inks. Red-orange from the logo leads; highlighter stays for secrets.
  static const brand = Color(0xFFFF5A36);
  static const brandShade = Color(0xFFC9381A);

  /// While a game is open its colour replaces the brand red-orange, so the Up next
  /// screen and every screen of that game read as one (set by GameHostScreen).
  static GameStyle? accent;

  static Color get primary => accent?.color ?? brand;
  static Color get primaryShade => accent?.shade ?? brandShade;

  /// Red-orange for text: the darker shade on cream, the bright one on navy.
  static Color get accentText => dark ? (accent?.color ?? brand) : primaryShade;
  static Color get onPrimary => accent?.ink ?? const Color(0xFFFFFFFF);
  static const highlighter = Color(0xFFFFE14D); // secrets sit on this
  static const stamp = brand;
  static const queen = stamp; // kept for the logo and avatars
  static const danger = Color(0xFFC8262B);
  static const ivory = Color(0xFFFFFFFF); // light ink on a coloured block
  static const ink = Color(0xFF1E2140); // deep navy
  static const coinBlack = ink;
  static const chalk = Color(0xFF4CB8F5);
  static const blue = chalk;
  static const teal = Color(0xFF137A66); // 4.9:1 on cream
  static const success = Color(0xFF1B7F4C);
  static const pink = Color(0xFFFF6B8A);
  static const orange = Color(0xFFFF9447);
  static const lilac = Color(0xFF8E6CF0);

  // Ink
  static Color get text => dark ? const Color(0xFFF6F1E7) : ink;
  static Color get muted => dark ? const Color(0xFFA9A9C4) : const Color(0xFF6B6D84); // 4.7:1 on cream, 7:1 on navy
  static const stickerEdge = ink; // outline around reveal text

  /// One colour per seat.
  static const players = [Color(0xFFFFC53D), brand, chalk, success, pink, lilac];
}

/// One colour and one illustration per game (DESIGN.md "Every game owns a colour").
class GameStyle {
  const GameStyle(this.color, {this.darkInk = false});

  final Color color;

  /// True when navy text reads better on [color] than white.
  final bool darkInk;

  Color get ink => darkInk ? AppColors.ink : Colors.white;

  /// A darker edge for chunky buttons and tiles in this colour.
  Color get shade => Color.lerp(color, AppColors.ink, 0.28)!;

  static const _styles = <String, GameStyle>{
    'guess-number': GameStyle(Color(0xFFFFC53D), darkInk: true),
    'guess-it': GameStyle(Color(0xFF4CB8F5), darkInk: true),
    'odd-one-out': GameStyle(Color(0xFF7A58EA)),
    'reverse-audio': GameStyle(Color(0xFFFF6B8A), darkInk: true),
    'stop-timer': GameStyle(Color(0xFF2BC4A4), darkInk: true),
    'poison-pass': GameStyle(Color(0xFF8BD650), darkInk: true),
    'dont-eat-poison': GameStyle(Color(0xFF8BD650), darkInk: true),
    'number-duel': GameStyle(Color(0xFFFF9447), darkInk: true),
    'word-chain': GameStyle(Color(0xFF5B8DEF), darkInk: true),
    'word-chain-duel': GameStyle(Color(0xFF5B8DEF), darkInk: true),
    'math-rush': GameStyle(Color(0xFFF2668B), darkInk: true),
    'math-duel': GameStyle(Color(0xFFF2668B), darkInk: true),
  };

  /// The flat background colour inside each tile illustration, sampled from the
  /// image border, so the art sits seamlessly on a full-width band.
  static const Map<String, Color> _artBackground = {
    'dont-eat-poison': Color(0xFF84D44C),
    'guess-it': Color(0xFF44BCFC),
    'guess-number': Color(0xFFFCC42C),
    'math-duel': Color(0xFFF45484),
    'math-rush': Color(0xFFF45484),
    'number-duel': Color(0xFFFC8C2C),
    'odd-one-out': Color(0xFF8C5CEC),
    'poison-pass': Color(0xFF84D44C),
    'reverse-audio': Color(0xFFFC548C),
    'stop-timer': Color(0xFF24CCAC),
    'word-chain-duel': Color(0xFF5484F4),
    'word-chain': Color(0xFF5484F4),
  };

  static Color artBackground(String gameKey) => _artBackground[gameKey] ?? of(gameKey).color;

  static GameStyle of(String gameKey) => _styles[gameKey] ?? const GameStyle(AppColors.brand);

  /// Square tile illustration.
  static String tileArt(String gameKey) => 'assets/art/tiles/$gameKey.jpg';

  /// One scene per how-to-play step, matching [GameInfo.rules]. Steps without their own
  /// scene reuse the shared ones so every card has a picture.
  static List<String> sceneArt(String gameKey) {
    String s(String name) => 'assets/art/scenes/$name.jpg';
    return switch (gameKey) {
      'guess-number' => [s('guess-number-1'), s('guess-number-2'), s('winner')],
      'guess-it' => [s('guess-it-1'), s('guess-it-2'), s('guess-it-3')],
      'odd-one-out' => [s('odd-one-out-1'), s('odd-one-out-2'), s('odd-one-out-3')],
      'reverse-audio' => [s('reverse-audio-1'), s('reverse-audio-2'), s('reverse-audio-3')],
      'stop-timer' => [s('stop-timer-1'), s('stop-timer-2'), s('winner')],
      'poison-pass' || 'dont-eat-poison' => [s('poison-1'), s('poison-2'), s('poison-3')],
      'number-duel' => [s('number-duel-1'), tileArt(gameKey), s('winner')],
      _ => [s('couch'), tileArt(gameKey), s('winner')],
    };
  }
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

  static ThemeData get current {
    final scheme = (AppColors.dark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.teal,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.danger,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: AppColors.dark ? Brightness.dark : Brightness.light, fontFamily: AppTheme.font);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text).copyWith(
            displayLarge: TextStyle(color: AppColors.text, fontSize: 56, fontWeight: FontWeight.w800, height: 0.95, letterSpacing: -1.5),
            displayMedium: TextStyle(color: AppColors.text, fontSize: 40, fontWeight: FontWeight.w800, height: 1.0, letterSpacing: -1),
            headlineMedium: TextStyle(color: AppColors.text, fontSize: 28, fontWeight: FontWeight.w800, height: 1.1, letterSpacing: -0.5),
            titleLarge: TextStyle(color: AppColors.text, fontSize: 22, fontWeight: FontWeight.w800),
            titleMedium: TextStyle(color: AppColors.text, fontSize: 17, fontWeight: FontWeight.w600),
            bodyLarge: TextStyle(color: AppColors.text, fontSize: 17, height: 1.4),
            bodyMedium: TextStyle(fontSize: 15, height: 1.4, color: AppColors.muted),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        systemOverlayStyle: AppColors.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(fontFamily: AppTheme.font, fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
      ),
      popupMenuTheme: PopupMenuThemeData(color: AppColors.surfaceHigh),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accentText,
          textStyle: const TextStyle(fontFamily: AppTheme.font, fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      dividerColor: AppColors.outline,
      cardTheme: CardThemeData(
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
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger, width: 2),
        ),
        hintStyle: TextStyle(color: AppColors.muted),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceHigh,
        contentTextStyle: TextStyle(fontFamily: AppTheme.font, color: AppColors.text, fontSize: 15),
        behavior: SnackBarBehavior.floating,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.muted),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.outline),
      ),
    );
  }
}
