import 'dart:math';

import '../games/game_catalog.dart';
import '../models/game_info.dart';

/// Game Night autopilot (SDLC section 5.7): picks the next game so the group
/// never has to scroll a menu. Each candidate is scored, then one of the top
/// three is picked at random, weighted by score, so the order feels chosen
/// but is never fixed.
class Autopilot {
  static String pickNext({
    required int playerCount,
    required List<String> playedTonight,
    String? lastGame,
    Map<String, int> thumbs = const {},
    required int blockIndex,
    required Random rng,
  }) {
    var candidates = GameCatalog.forPlayers(playerCount);
    if (playerCount >= 3) candidates = candidates.where((g) => !g.isDuo).toList();
    final inRotation = candidates.where((g) => !GameCatalog.notInRotation.contains(g.key)).toList();
    if (inRotation.isNotEmpty) candidates = inRotation;
    if (candidates.length > 1 && lastGame != null) {
      candidates = candidates.where((g) => g.key != lastGame).toList();
    }
    if (candidates.isEmpty) return GameCatalog.all.first.key;

    final lastEnergy = lastGame == null ? null : GameCatalog.byKey(lastGame).energy;
    final scored = [
      for (final game in candidates)
        (game: game, score: _score(game, playedTonight, lastEnergy, thumbs, blockIndex)),
    ]..sort((a, b) => b.score.compareTo(a.score));

    final top = scored.take(3).toList();
    final total = top.fold<double>(0, (sum, c) => sum + c.score);
    var roll = rng.nextDouble() * total;
    for (final c in top) {
      roll -= c.score;
      if (roll <= 0) return c.game.key;
    }
    return top.first.game.key;
  }

  static double _score(
    GameInfo game,
    List<String> playedTonight,
    Energy? lastEnergy,
    Map<String, int> thumbs,
    int blockIndex,
  ) {
    var score = 1.0;
    if (!playedTonight.contains(game.key)) score += 3;
    if (lastEnergy != null && game.energy != lastEnergy) score += 2;
    if (blockIndex < 2 && isWarmUpFriendly(game.key)) score += 1;
    score += (thumbs[game.key] ?? 0).clamp(-2, 2) * 1.5;
    return max(0.2, score);
  }

  /// Easy talking games open the night while the group learns the app.
  static bool isWarmUpFriendly(String key) => GameCatalog.byKey(key).energy == Energy.talk;
}
