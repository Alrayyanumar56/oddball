/// Everyone Holds scoring, kept free of Flutter so it can be unit-tested.
class EveryoneHoldsRules {
  /// The final duel: each duellist guessed the other's number. The closer guess
  /// gets n + 1, the other n - 1. Equally close guesses are a draw and both get n,
  /// so the order the phone was passed in never decides a tie.
  static ({int a, int b}) duel(double distanceA, double distanceB, int players) {
    if ((distanceA - distanceB).abs() < 1e-9) return (a: players, b: players);
    return distanceA < distanceB ? (a: players + 1, b: players - 1) : (a: players - 1, b: players + 1);
  }
}
