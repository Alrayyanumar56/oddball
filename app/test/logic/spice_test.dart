import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_games/logic/spice.dart';
import 'package:party_games/models/content.dart';

void main() {
  test('starts low and rises by 0.1 per block up to 1', () {
    final spice = Spice();
    expect(spice.level, closeTo(0.3, 1e-9));
    for (var i = 0; i < 20; i++) {
      spice.blockFinished();
    }
    expect(spice.level, closeTo(1.0, 1e-9));
  });

  test('family mode caps the level at 0.6', () {
    final spice = Spice(familyMode: true);
    for (var i = 0; i < 20; i++) {
      spice.blockFinished();
    }
    expect(spice.level, closeTo(0.6, 1e-9));
  });

  test('tier shares follow the level', () {
    final spice = Spice()..level = 0.4;
    final rng = Random(11);
    var wild = 0;
    const rounds = 20000;
    for (var i = 0; i < rounds; i++) {
      final round = spice.startRound();
      if (round.pickTier(rng, playerId: 'p${i % 6}') == Tier.wild) wild++;
      round.finish();
    }
    // Below the pity threshold the shares are the plain formula: wild = 0.15 x 0.4 = 6%.
    expect(wild / rounds, closeTo(0.06, 0.015));
  });

  test('allows at most one chaos card per round', () {
    final spice = Spice()..level = 1.0;
    final rng = Random(12);
    for (var r = 0; r < 200; r++) {
      final round = spice.startRound();
      var chaos = 0;
      for (var p = 0; p < 10; p++) {
        if (round.pickTier(rng, playerId: 'p$p') == Tier.chaos) chaos++;
      }
      expect(chaos, lessThanOrEqualTo(1));
    }
  });

  test('never gives the same player chaos in two rounds running', () {
    final spice = Spice()..level = 1.0;
    final rng = Random(13);
    String? lastChaosPlayer;
    for (var r = 0; r < 500; r++) {
      final round = spice.startRound();
      final tier = round.pickTier(rng, playerId: 'solo');
      if (tier == Tier.chaos) {
        expect(lastChaosPlayer, isNot('solo'));
        lastChaosPlayer = 'solo';
      } else {
        lastChaosPlayer = null;
      }
      round.finish();
    }
  });

  test('guarantees chaos after four quiet rounds when spicy', () {
    final spice = Spice()..level = 0.8;
    final rng = Random(14);
    var quiet = 0;
    for (var r = 0; r < 300; r++) {
      final round = spice.startRound();
      final tier = round.pickTier(rng, playerId: 'p${r % 5}');
      round.finish();
      if (tier == Tier.chaos) {
        quiet = 0;
      } else {
        quiet++;
      }
      expect(quiet, lessThanOrEqualTo(Spice.pityRounds));
    }
  });
}
