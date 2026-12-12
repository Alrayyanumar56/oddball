import 'dart:math';

import '../models/content.dart';

/// How wild the content gets. Players never see it.
///
/// There is no warm-up: from the very first round any player can get a normal card,
/// a wild one or pure chaos (a 10 billion salary next to a minus 10,000 one), because
/// the absurd picks are what start the conversation. Each pick is independent, so two
/// players in the same round can both land on chaos. Family-friendly mode keeps the
/// same randomness with fewer chaos cards.
class Spice {
  Spice({this.familyMode = false});

  static const double wildShare = 0.30;
  static const double chaosShare = 0.20;
  static const double familyChaosShare = 0.08;

  bool familyMode;

  /// Fixed intensity, kept for games that scale a gap by it (Odd One Out's number rounds).
  double get level => familyMode ? 0.6 : 1.0;

  double get chaos => familyMode ? familyChaosShare : chaosShare;

  /// Nothing ramps up between blocks any more; kept so the night controller stays simple.
  void blockFinished() {}

  /// Call at the start of each round; pick every player's tier through the round.
  SpiceRound startRound() => SpiceRound(this);
}

/// Tier picks for one round.
class SpiceRound {
  SpiceRound(this._spice);

  final Spice _spice;

  Tier pickTier(Random rng, {required String playerId}) {
    final roll = rng.nextDouble();
    if (roll < _spice.chaos) return Tier.chaos;
    if (roll < _spice.chaos + Spice.wildShare) return Tier.wild;
    return Tier.normal;
  }

  /// Kept for callers; there is no state to carry between rounds.
  void finish() {}
}
