import 'package:flutter_test/flutter_test.dart';
import 'package:oddball/logic/everyone_holds_rules.dart';

void main() {
  test('equal guesses share the points, whoever went first', () {
    expect(EveryoneHoldsRules.duel(0.4, 0.4, 5), (a: 5, b: 5));
  });

  test('the closer guess wins', () {
    expect(EveryoneHoldsRules.duel(0.1, 0.4, 5), (a: 6, b: 4));
    expect(EveryoneHoldsRules.duel(0.9, 0.4, 5), (a: 4, b: 6));
  });
}
