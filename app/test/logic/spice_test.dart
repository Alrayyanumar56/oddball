import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:oddball/logic/spice.dart';
import 'package:oddball/models/content.dart';

Map<Tier, double> shares(Spice spice, {int rounds = 20000, int seed = 11}) {
  final rng = Random(seed);
  final counts = {for (final t in Tier.values) t: 0};
  for (var i = 0; i < rounds; i++) {
    final round = spice.startRound();
    final tier = round.pickTier(rng, playerId: 'p${i % 6}');
    counts[tier] = counts[tier]! + 1;
    round.finish();
  }
  return {for (final e in counts.entries) e.key: e.value / rounds};
}

void main() {
  test('wild and chaos show up from the very first round, with no warm-up', () {
    final s = shares(Spice());
    expect(s[Tier.chaos], closeTo(Spice.chaosShare, 0.015));
    expect(s[Tier.wild], closeTo(Spice.wildShare, 0.015));
  });

  test('the odds do not change as blocks finish', () {
    final spice = Spice();
    final before = shares(spice, seed: 3);
    for (var i = 0; i < 10; i++) {
      spice.blockFinished();
    }
    final after = shares(spice, seed: 3);
    expect(after[Tier.chaos], closeTo(before[Tier.chaos]!, 1e-9));
  });

  test('two players in the same round can both get chaos', () {
    final spice = Spice();
    final rng = Random(12);
    var doubleChaos = false;
    for (var r = 0; r < 500 && !doubleChaos; r++) {
      final round = spice.startRound();
      final a = round.pickTier(rng, playerId: 'a');
      final b = round.pickTier(rng, playerId: 'b');
      doubleChaos = a == Tier.chaos && b == Tier.chaos;
    }
    expect(doubleChaos, isTrue);
  });

  test('family mode gives fewer chaos cards', () {
    final s = shares(Spice(familyMode: true));
    expect(s[Tier.chaos], closeTo(Spice.familyChaosShare, 0.015));
  });
}
