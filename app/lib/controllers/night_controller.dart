import 'dart:math';

import 'package:get/get.dart';

import '../logic/autopilot.dart';
import '../logic/scoring.dart';
import '../logic/spice.dart';
import '../models/night.dart';
import '../models/player.dart';
import '../services/storage_service.dart';

/// Result of one block (three rounds of one game).
class BlockResult {
  const BlockResult({required this.gameKey, required this.rawScores, required this.placement});

  final String gameKey;
  final Map<String, int> rawScores;
  final Map<String, int> placement;
}

/// Everything about tonight: who is playing, night points, what has been played,
/// the hidden spice level, and the history of past nights.
class NightController extends GetxController {
  NightController(this._storage, {bool familyMode = false}) : spice = Spice(familyMode: familyMode);

  final StorageService _storage;
  static const String _historyKey = 'nights';
  final Random rng = Random();

  final players = <Player>[].obs;
  final nightPoints = <String, int>{}.obs;
  final playedGames = <String>[].obs;
  final active = false.obs;
  final history = <NightRecord>[].obs;
  Spice spice;
  final Map<String, int> thumbs = {};
  final Set<String> rulesSeen = {};
  String? lastGame;

  /// The game on screen right now, so its menu can restart it.
  String? currentGame;
  DateTime? _startedAt;
  BlockResult? lastBlock;

  int get blockIndex => playedGames.length;

  void loadHistory() {
    final saved = _storage.readJson(_historyKey);
    if (saved is List) {
      history.assignAll(saved.map((n) => NightRecord.fromJson(Map<String, dynamic>.from(n as Map))));
    }
  }

  void startNight(List<Player> group, {required bool familyMode}) {
    players.assignAll(group);
    nightPoints.assignAll({for (final p in group) p.id: 0});
    playedGames.clear();
    thumbs.clear();
    rulesSeen.clear();
    lastGame = null;
    lastBlock = null;
    spice = Spice(familyMode: familyMode);
    _startedAt = DateTime.now();
    active.value = true;
  }

  String nextGame() => Autopilot.pickNext(
        playerCount: players.length,
        playedTonight: playedGames,
        lastGame: lastGame,
        thumbs: thumbs,
        blockIndex: blockIndex,
        rng: rng,
      );

  /// Records a finished block: converts raw scores to night points and turns up the spice.
  BlockResult finishBlock(String gameKey, Map<String, int> rawScores) {
    final placement = placementPoints({for (final p in players) p.id: rawScores[p.id] ?? 0});
    placement.forEach((id, points) => nightPoints[id] = (nightPoints[id] ?? 0) + points);
    playedGames.add(gameKey);
    lastGame = gameKey;
    spice.blockFinished();
    lastBlock = BlockResult(gameKey: gameKey, rawScores: rawScores, placement: placement);
    return lastBlock!;
  }

  void rate(String gameKey, bool liked) => thumbs[gameKey] = (thumbs[gameKey] ?? 0) + (liked ? 1 : -1);

  String nameOf(String playerId) =>
      players.firstWhere((p) => p.id == playerId, orElse: () => const Player(id: '', name: '?')).name;

  /// Players sorted by night points, best first.
  List<MapEntry<Player, int>> get standings {
    final list = [for (final p in players) MapEntry(p, nightPoints[p.id] ?? 0)];
    list.sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  /// Ends the night and keeps it in the history list.
  Future<void> endNight() async {
    if (!active.value) return;
    if (playedGames.isNotEmpty) {
      final record = NightRecord(
        id: StorageService.newId(),
        startedAt: _startedAt ?? DateTime.now(),
        endedAt: DateTime.now(),
        playerNames: {for (final p in players) p.id: p.name},
        points: Map<String, int>.from(nightPoints),
        gamesPlayed: List<String>.from(playedGames),
      );
      history.insert(0, record);
      await _storage.writeJson(_historyKey, history.map((n) => n.toJson()).toList());
    }
    active.value = false;
  }

  Future<void> deleteNight(String id) async {
    history.removeWhere((n) => n.id == id);
    await _storage.writeJson(_historyKey, history.map((n) => n.toJson()).toList());
  }
}
