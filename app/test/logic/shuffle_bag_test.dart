import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_games/logic/shuffle_bag.dart';

void main() {
  Set<String> ids(int n) => {for (var i = 0; i < n; i++) 'item-$i'};

  test('never repeats an item before the whole deck has been served', () {
    final bag = ShuffleBag();
    final eligible = ids(50);
    final rng = Random(1);
    final served = <String>{};
    for (var i = 0; i < 50; i++) {
      final next = bag.next(eligible, rng)!;
      expect(served.contains(next), isFalse, reason: 'repeated $next at draw $i');
      served.add(next);
    }
    expect(served, eligible);
  });

  test('does not serve recently played items first after a refill', () {
    final bag = ShuffleBag();
    final eligible = ids(30);
    final rng = Random(2);
    final firstCycle = [for (var i = 0; i < 30; i++) bag.next(eligible, rng)!];
    final lastFive = firstCycle.sublist(25).toSet();
    final secondCycleStart = [for (var i = 0; i < 5; i++) bag.next(eligible, rng)!];
    expect(secondCycleStart.toSet().intersection(lastFive), isEmpty);
  });

  test('drops items that are no longer eligible', () {
    final bag = ShuffleBag();
    final rng = Random(3);
    bag.next(ids(10), rng);
    final smaller = {'item-0', 'item-1'};
    for (var i = 0; i < 6; i++) {
      expect(smaller.contains(bag.next(smaller, rng)), isTrue);
    }
  });

  test('serves newly added items within the current cycle', () {
    final bag = ShuffleBag();
    final rng = Random(4);
    final eligible = ids(20);
    for (var i = 0; i < 5; i++) {
      bag.next(eligible, rng);
    }
    final withNew = {...eligible, 'brand-new'};
    final rest = [for (var i = 0; i < 16; i++) bag.next(withNew, rng)];
    expect(rest, contains('brand-new'));
  });

  test('returns null for an empty eligible set', () {
    expect(ShuffleBag().next(<String>{}, Random(5)), isNull);
  });

  test('rarely serves items players usually skip', () {
    final rng = Random(6);
    var skippedServed = 0;
    for (var trial = 0; trial < 200; trial++) {
      final bag = ShuffleBag();
      final first = bag.next(ids(10), rng, weights: {'item-0': 0.05});
      if (first == 'item-0') skippedServed++;
    }
    // Unweighted it would come first about 1 time in 10 (20 of 200).
    expect(skippedServed, lessThan(8));
  });

  test('survives a round trip through JSON', () {
    final bag = ShuffleBag();
    final rng = Random(7);
    final eligible = ids(8);
    bag.next(eligible, rng);
    bag.next(eligible, rng);
    final restored = ShuffleBag.fromJson(bag.toJson());
    expect(restored.order, bag.order);
    expect(restored.cursor, bag.cursor);
    expect(restored.recent, bag.recent);
    expect(restored.known, bag.known);
  });
}
