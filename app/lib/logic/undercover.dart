import 'dart:math';

import '../models/number_theme.dart';

/// Rules for Odd One Out (the Undercover-style game), kept free of Flutter so
/// every rule can be unit-tested and explained on its own.
///
/// Roles:
/// - civilian: gets the group's word.
/// - undercover: gets a close but different word, and is not told.
/// - mrWhite: gets no word at all, and is told so. If voted out, he gets one
///   guess at the civilians' word; guessing right wins the round outright.
enum Role { civilian, undercover, mrWhite }

/// Whether Mr. White may give the first clue. Off by default: with no word,
/// going first leaves him nothing to copy, which is usually an instant loss.
enum WhiteFirst { off, on, random }

enum Winner { civilians, impostors, mrWhite }

class Undercover {
  /// How many of each role for a table of [players]:
  /// 3–4 → 1 undercover; 5–6 → 1 undercover + Mr. White; 7+ → 2 undercover + Mr. White.
  /// With [mrWhite] false, Mr. White's seat becomes a civilian.
  ///
  /// The group may pick the counts themselves ([undercovers], [whites]; null = auto).
  /// Their choice is capped so impostors always start outnumbered by civilians
  /// (otherwise the impostors would win before the first clue), and there is
  /// always at least one impostor.
  static ({int undercover, int mrWhite}) roleCounts(int players, {bool mrWhite = true, int? undercovers, int? whites}) {
    var undercover = undercovers ?? (players >= 7 ? 2 : 1);
    var white = whites ?? (mrWhite && players >= 5 ? 1 : 0);
    final maxImpostors = max(1, (players - 1) ~/ 2);
    white = white.clamp(0, maxImpostors);
    undercover = undercover.clamp(0, maxImpostors - white);
    if (undercover + white == 0) undercover = 1;
    return (undercover: undercover, mrWhite: white);
  }

  /// Deals roles at random. Returns player id → role.
  static Map<String, Role> assignRoles(List<String> playerIds, Random rng,
      {bool mrWhite = true, int? undercovers, int? whites}) {
    final counts = roleCounts(playerIds.length, mrWhite: mrWhite, undercovers: undercovers, whites: whites);
    final shuffled = List.of(playerIds)..shuffle(rng);
    final roles = <String, Role>{};
    for (var i = 0; i < shuffled.length; i++) {
      roles[shuffled[i]] = i < counts.undercover
          ? Role.undercover
          : i < counts.undercover + counts.mrWhite
              ? Role.mrWhite
              : Role.civilian;
    }
    return roles;
  }

  /// The speaking order for one clue round: a random seat starts and the order
  /// goes round the table from there. [whiteFirst] decides whether Mr. White
  /// may start: off → if he would start, the next seat starts instead;
  /// on → he always starts; random → no rule.
  static List<String> clueOrder(
    List<String> aliveInSeatOrder,
    Map<String, Role> roles,
    WhiteFirst whiteFirst,
    Random rng,
  ) {
    if (aliveInSeatOrder.isEmpty) return const [];
    final n = aliveInSeatOrder.length;
    var start = rng.nextInt(n);
    final whiteIndex = aliveInSeatOrder.indexWhere((id) => roles[id] == Role.mrWhite);
    if (whiteIndex >= 0) {
      if (whiteFirst == WhiteFirst.on) start = whiteIndex;
      if (whiteFirst == WhiteFirst.off && start == whiteIndex && n > 1) start = (start + 1) % n;
    }
    return [for (var i = 0; i < n; i++) aliveInSeatOrder[(start + i) % n]];
  }

  /// Who has won, or null if the game goes on.
  /// Civilians win when every undercover and Mr. White is out.
  /// The impostors win when they are no longer outnumbered by civilians.
  static Winner? outcome(Iterable<String> aliveIds, Map<String, Role> roles) {
    final alive = aliveIds.map((id) => roles[id]!).toList();
    final impostors = alive.where((r) => r != Role.civilian).length;
    final civilians = alive.length - impostors;
    if (impostors == 0) return Winner.civilians;
    if (impostors >= civilians) return Winner.impostors;
    return null;
  }

  /// Points for the round. Civilians win: 2 each. Impostors win: 4 each for the
  /// undercover players and Mr. White. Mr. White guesses the word: 6, nobody else scores.
  static Map<String, int> scores(Map<String, Role> roles, Winner winner) => {
        for (final e in roles.entries)
          e.key: switch (winner) {
            Winner.civilians => e.value == Role.civilian ? 2 : 0,
            Winner.impostors => e.value == Role.civilian ? 0 : 4,
            Winner.mrWhite => e.value == Role.mrWhite ? 6 : 0,
          },
      };

  /// A number round: civilians share one value, the undercover gets another
  /// that is far enough off to show up in clues, but not so far that it is
  /// obvious on the first one. [level] is the night's spice (0..1): early in the
  /// night the gap is about 3×, late in the night up to 10×.
  static ({double civilian, double undercover}) numberPair(
    NumberTheme theme,
    ThemeRange range,
    double level,
    Random rng,
    double Function(double value) round,
  ) {
    final span = range.max - range.min;
    final civilian = round(range.min + span * (0.2 + 0.6 * rng.nextDouble()));
    double odd;
    if (theme.logScale) {
      final factor = 3 + 7 * level.clamp(0.0, 1.0);
      // Go up or down, whichever keeps the value inside the wild range.
      final up = civilian * factor;
      final down = civilian / factor;
      final canGoUp = up <= range.wildMax;
      final canGoDown = down >= max(range.wildMin, 1);
      final goUp = canGoUp && (!canGoDown || rng.nextBool());
      odd = round(goUp ? up : down);
    } else {
      final gap = span * (0.3 + 0.4 * level.clamp(0.0, 1.0));
      final up = civilian + gap;
      final down = civilian - gap;
      final goUp = up <= range.wildMax && (down < range.wildMin || rng.nextBool());
      odd = round(goUp ? up : down);
    }
    if (odd == civilian) odd = round(civilian * 2);
    return (civilian: civilian, undercover: odd);
  }
}
