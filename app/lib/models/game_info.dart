/// The feel of a game; the autopilot alternates energies so the night stays varied.
enum Energy { talk, bluff, reflex, audio }

/// One game in the catalogue. Engines are shared; each game is a configuration of one.
class GameInfo {
  const GameInfo({
    required this.key,
    required this.name,
    required this.tagline,
    required this.minPlayers,
    required this.maxPlayers,
    required this.energy,
    required this.isDuo,
    required this.rules,
  });

  final String key;
  final String name;
  final String tagline;
  final int minPlayers;
  final int maxPlayers;
  final Energy energy;
  final bool isDuo;

  /// Three short lines shown on the rules card before the first block.
  final List<String> rules;

  bool fits(int playerCount) {
    if (playerCount < minPlayers || playerCount > maxPlayers) return false;
    // With exactly two players, prefer games built for two; the others still fit if allowed.
    return true;
  }
}
