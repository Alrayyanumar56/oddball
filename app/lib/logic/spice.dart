import 'dart:math';

import '../models/content.dart';

/// Hidden spice level (SDLC section 5.2). Players never see it.
///
/// It starts low so the first rounds are believable, rises by 0.1 after every
/// block so the night gets sillier, and scales how often Wild and Chaos content
/// appears. Family-friendly mode caps it at 0.6.
class Spice {
  Spice({this.familyMode = false, double start = 0.3}) : level = start;

  /// After this many rounds without chaos, a spicy night guarantees one.
  static const int pityRounds = 4;
  static const double wildShare = 0.15;
  static const double chaosShare = 0.05;

  bool familyMode;
  double level;
  int roundsSinceChaos = 0;

  /// The player who got chaos last round; they cannot get it twice running.
  String? lastChaosPlayer;

  double get cap => familyMode ? 0.6 : 1.0;

  void blockFinished() => level = min(cap, level + 0.1);

  /// Call at the start of each round; pick every player's tier through the round.
  SpiceRound startRound() => SpiceRound(this);
}

/// Tier picks for one round, enforcing the guardrails across all players in it.
class SpiceRound {
  SpiceRound(this._spice);

  final Spice _spice;
  bool _chaosUsed = false;
  String? _chaosPlayer;

  Tier pickTier(Random rng, {required String playerId}) {
    final s = _spice.level.clamp(0.0, 1.0);
    final chaosAllowed = !_chaosUsed && playerId != _spice.lastChaosPlayer;

    // Guardrail 3: on a spicy night, a long quiet spell ends with a chaos card.
    if (chaosAllowed && s > 0.5 && _spice.roundsSinceChaos >= Spice.pityRounds) {
      return _takeChaos(playerId);
    }

    final roll = rng.nextDouble();
    final chaos = Spice.chaosShare * s;
    final wild = Spice.wildShare * s;
    if (roll < chaos && chaosAllowed) return _takeChaos(playerId);
    if (roll < chaos + wild) return Tier.wild;
    return Tier.normal;
  }

  /// Records the round's outcome for the next round's guardrails.
  void finish() {
    if (_chaosUsed) {
      _spice.roundsSinceChaos = 0;
      _spice.lastChaosPlayer = _chaosPlayer;
    } else {
      _spice.roundsSinceChaos++;
      _spice.lastChaosPlayer = null;
    }
  }

  Tier _takeChaos(String playerId) {
    // Guardrail 1: at most one chaos card per round.
    _chaosUsed = true;
    _chaosPlayer = playerId;
    return Tier.chaos;
  }
}
