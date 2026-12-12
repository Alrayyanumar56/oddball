import 'package:flutter_test/flutter_test.dart';
import 'package:oddball/logic/hot_seat_rules.dart';

void main() {
  group('judge', () {
    test('says higher or lower when the guess is off', () {
      expect(HotSeatRules.judge(100, 1000), Verdict.higher);
      expect(HotSeatRules.judge(5000, 1000), Verdict.lower);
    });
    test('within 5% is a hit for big numbers', () {
      expect(HotSeatRules.judge(1040, 1000), Verdict.hit);
      expect(HotSeatRules.judge(1060, 1000), Verdict.lower);
    });
    test('small numbers must be exact', () {
      expect(HotSeatRules.judge(31, 30), Verdict.lower);
      expect(HotSeatRules.judge(30, 30), Verdict.hit);
      expect(HotSeatRules.judge(0, -1), Verdict.lower);
      expect(HotSeatRules.judge(-1, -1), Verdict.hit);
    });
  });

  group('roundScores', () {
    test('the hitter gets a bonus that shrinks with each lap', () {
      final lap1 = HotSeatRules.roundScores(actual: 50, holderId: 'h', bestGuesses: {'a': 50, 'b': 20}, hitterId: 'a', hitLap: 1);
      final lap3 = HotSeatRules.roundScores(actual: 50, holderId: 'h', bestGuesses: {'a': 50, 'b': 20}, hitterId: 'a', hitLap: 3);
      expect(lap1['a']! - lap3['a']!, 2);
    });
    test('the holder scores 2 when found, 1 when close, 0 otherwise', () {
      expect(HotSeatRules.roundScores(actual: 50, holderId: 'h', bestGuesses: {'a': 50}, hitterId: 'a', hitLap: 1)['h'], 2);
      expect(HotSeatRules.roundScores(actual: 1000, holderId: 'h', bestGuesses: {'a': 1080})['h'], 1);
      expect(HotSeatRules.roundScores(actual: 1000, holderId: 'h', bestGuesses: {'a': 5})['h'], 0);
    });
  });

  test('keepBest keeps the closest guess', () {
    final best = <String, double>{};
    HotSeatRules.keepBest(best, 'a', 10, 100);
    HotSeatRules.keepBest(best, 'a', 90, 100);
    HotSeatRules.keepBest(best, 'a', 1000, 100);
    expect(best['a'], 90);
  });
}
