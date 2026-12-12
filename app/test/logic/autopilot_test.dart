import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:oddball/games/game_catalog.dart';
import 'package:oddball/logic/autopilot.dart';

void main() {
  test('never repeats the game that was just played', () {
    for (var seed = 0; seed < 200; seed++) {
      final next = Autopilot.pickNext(
        playerCount: 5,
        playedTonight: const [GameCatalog.guessNumber],
        lastGame: GameCatalog.guessNumber,
        blockIndex: 1,
        rng: Random(seed),
      );
      expect(next, isNot(GameCatalog.guessNumber));
    }
  });

  test('two players only get games that work for two', () {
    for (var seed = 0; seed < 200; seed++) {
      final next = Autopilot.pickNext(playerCount: 2, playedTonight: const [], blockIndex: 0, rng: Random(seed));
      expect(GameCatalog.byKey(next).minPlayers, lessThanOrEqualTo(2));
    }
  });

  test('three or more players never get duo games', () {
    for (var seed = 0; seed < 200; seed++) {
      final next = Autopilot.pickNext(playerCount: 4, playedTonight: const [], blockIndex: 3, rng: Random(seed));
      expect(GameCatalog.byKey(next).isDuo, isFalse);
    }
  });

  test('prefers games not played yet tonight', () {
    var fresh = 0;
    const played = [GameCatalog.guessNumber, GameCatalog.guessIt, GameCatalog.oddOneOut];
    for (var seed = 0; seed < 200; seed++) {
      final next = Autopilot.pickNext(
        playerCount: 5,
        playedTonight: played,
        lastGame: GameCatalog.oddOneOut,
        blockIndex: 3,
        rng: Random(seed),
      );
      if (!played.contains(next)) fresh++;
    }
    expect(fresh, greaterThan(180));
  });

  test('opens the night with a talking game', () {
    var talk = 0;
    for (var seed = 0; seed < 200; seed++) {
      final next = Autopilot.pickNext(playerCount: 5, playedTonight: const [], blockIndex: 0, rng: Random(seed));
      if (Autopilot.isWarmUpFriendly(next)) talk++;
    }
    expect(talk, greaterThan(100));
  });

  test('a thumbs-down game is rarely picked', () {
    var picked = 0;
    for (var seed = 0; seed < 300; seed++) {
      final next = Autopilot.pickNext(
        playerCount: 5,
        playedTonight: const [],
        blockIndex: 4,
        thumbs: const {GameCatalog.mathRush: -2},
        rng: Random(seed),
      );
      if (next == GameCatalog.mathRush) picked++;
    }
    expect(picked, lessThan(15));
  });

  test('the random night never picks Word Chain or Math Rush', () {
    final rng = Random(21);
    for (var i = 0; i < 300; i++) {
      final next = Autopilot.pickNext(playerCount: 3 + i % 5, playedTonight: const [], blockIndex: i % 6, rng: rng);
      expect(GameCatalog.notInRotation, isNot(contains(next)));
    }
  });
}
