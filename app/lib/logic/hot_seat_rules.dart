import 'scoring.dart';

/// What the app says after a guess. The app judges, not the holder, so the
/// higher/lower answers are always true even if the holder bluffs in conversation.
enum Verdict { higher, lower, hit }

/// Hot Seat played the way the short-form videos play it: a lap of questions,
/// then a lap of guesses out loud with the app answering higher or lower,
/// repeated until someone hits the number or the laps run out.
class HotSeatRules {
  /// Question-and-guess laps before the number is revealed anyway.
  static const int maxLaps = 3;

  /// How close counts as a hit. Below 100 (ages, small weights, -1) the guess
  /// must be the exact whole number; from 100 up, within 5% counts, because
  /// nobody can hit a salary of Rs 47,300 to the rupee.
  static double hitTolerance(double actual) => actual.abs() < 100 ? 0.5 : actual.abs() * 0.05;

  static Verdict judge(double guess, double actual) {
    if ((guess - actual).abs() <= hitTolerance(actual)) return Verdict.hit;
    return guess < actual ? Verdict.higher : Verdict.lower;
  }

  /// Bonus for the player who hits it, larger the earlier it happens.
  static int hitBonus(int lap) => switch (lap) { 1 => 4, 2 => 3, _ => 2 };

  /// Final points for one round.
  /// - Guessers: ranked by their closest guess (see [rankScores]), plus [hitBonus] for the hitter.
  /// - Holder: 2 if the number was found, 1 if the best guess was within 10%, else 0.
  ///   The holder only scores when people get close, so bluffing about the
  ///   number costs the holder points.
  static Map<String, int> roundScores({
    required double actual,
    required String holderId,
    required Map<String, double> bestGuesses,
    String? hitterId,
    int? hitLap,
  }) {
    final scores = rankScores(actual, bestGuesses);
    if (hitterId != null && hitLap != null) {
      scores[hitterId] = (scores[hitterId] ?? 0) + hitBonus(hitLap);
    }
    final bestWithin10 = bestGuesses.values.any((g) => (g - actual).abs() <= actual.abs() * 0.1);
    scores[holderId] = hitterId != null ? 2 : (bestWithin10 ? 1 : 0);
    return scores;
  }

  /// Keeps each player's closest guess so far.
  static void keepBest(Map<String, double> best, String playerId, double guess, double actual) {
    final current = best[playerId];
    if (current == null || guessDistance(guess, actual) < guessDistance(current, actual)) {
      best[playerId] = guess;
    }
  }
}
