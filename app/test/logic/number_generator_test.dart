import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:oddball/logic/number_generator.dart';
import 'package:oddball/models/content.dart';
import 'package:oddball/models/number_theme.dart';

const moneyRange = ThemeRange(region: 'PK', min: 100, max: 10000000, wildMin: 1, wildMax: 500000000);

final money = NumberTheme(
  key: 'money',
  name: 'Money',
  unitKind: UnitKind.currency,
  logScale: true,
  reveal: 'Your money',
  intro: '',
  period: null,
  ranges: const [moneyRange],
  chaos: const [
    ChaosValue(id: 'sofa', value: 0.005, relativeTo: 'min', flavour: 'Found it under the sofa.', familySafe: true),
    ChaosValue(id: 'rude', value: 5, relativeTo: null, flavour: 'Not for kids.', familySafe: false),
  ],
);

void main() {
  test('normal values stay inside the region range', () {
    final rng = Random(21);
    for (var i = 0; i < 1000; i++) {
      final v = NumberGenerator.generate(money, moneyRange, Tier.normal, rng).value;
      expect(v, inInclusiveRange(95, 10500000));
    }
  });

  test('log scale puts about half the values below the geometric middle', () {
    final rng = Random(22);
    final middle = sqrt(moneyRange.min * moneyRange.max);
    var below = 0;
    for (var i = 0; i < 2000; i++) {
      if (NumberGenerator.generate(money, moneyRange, Tier.normal, rng).value < middle) below++;
    }
    expect(below / 2000, closeTo(0.5, 0.05));
  });

  test('wild values fall outside the normal range but inside the wild range', () {
    final rng = Random(23);
    for (var i = 0; i < 500; i++) {
      final v = NumberGenerator.generate(money, moneyRange, Tier.wild, rng).value;
      final low = v >= 1 && v <= 100;
      final high = v >= 10000000 && v <= 500000000;
      expect(low || high, isTrue, reason: '$v');
    }
  });

  test('chaos values come from the curated pool with a flavour line', () {
    final rng = Random(24);
    final result = NumberGenerator.generate(money, moneyRange, Tier.chaos, rng, familySafe: true);
    expect(result.flavour, 'Found it under the sofa.');
    expect(result.value, closeTo(0.5, 1e-9));
    expect(result.tier, Tier.chaos);
  });

  test('a chaos value with no flavour line shows just the number', () {
    const bare = NumberTheme(
      key: 'age', name: 'Age', unitKind: UnitKind.years, logScale: false, reveal: 'Your age', intro: '', period: null,
      ranges: [moneyRange],
      chaos: [ChaosValue(id: 'unborn', value: -1, relativeTo: null, flavour: '', familySafe: true)],
    );
    final result = NumberGenerator.generate(bare, moneyRange, Tier.chaos, Random(1));
    expect(result.value, -1);
    expect(result.flavour, isNull);
  });

  test('rounds to numbers a person would say', () {
    expect(NumberGenerator.humanRound(4713, UnitKind.currency), 4700);
    expect(NumberGenerator.humanRound(85342, UnitKind.currency), 85000);
    expect(NumberGenerator.humanRound(0.4567, UnitKind.currency), closeTo(0.46, 1e-9));
    expect(NumberGenerator.humanRound(37.6, UnitKind.currency), 38);
    expect(NumberGenerator.humanRound(34.4, UnitKind.years), 34);
    expect(NumberGenerator.humanRound(3.27, UnitKind.weight), closeTo(3.3, 1e-9));
  });

  test('Everyone Holds values are at least three times apart', () {
    for (var seed = 0; seed < 20; seed++) {
      final rng = Random(seed);
      final values = NumberGenerator.generateSpread(
        money,
        moneyRange,
        List.filled(6, Tier.normal),
        rng,
      ).map((g) => g.value).toList();
      for (var i = 0; i < values.length; i++) {
        for (var j = i + 1; j < values.length; j++) {
          final ratio = max(values[i], values[j]) / min(values[i], values[j]);
          expect(ratio, greaterThanOrEqualTo(2.9), reason: 'seed $seed: ${values[i]} vs ${values[j]}');
        }
      }
    }
  });
}
