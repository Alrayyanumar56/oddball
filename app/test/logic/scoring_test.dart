import 'package:flutter_test/flutter_test.dart';
import 'package:oddball/logic/scoring.dart';

void main() {
  group('guessDistance', () {
    test('is zero for an exact guess', () {
      expect(guessDistance(500, 500), 0);
    });

    test('treats being double and being half as equally far', () {
      expect(guessDistance(200, 100), closeTo(guessDistance(50, 100), 0.02));
    });

    test('works when the real value is zero', () {
      expect(guessDistance(0, 0), 0);
      expect(guessDistance(10, 0), greaterThan(0));
    });

    test('tells negative numbers apart from positive ones', () {
      expect(guessDistance(1, -1), greaterThan(0));
      expect(guessDistance(-1, -1), 0);
    });
  });

  group('rankScores (Hot Seat)', () {
    test('gives N points to the closest guess down to 1 for the farthest', () {
      final scores = rankScores(100, {'a': 90, 'b': 300, 'c': 1000});
      expect(scores['a'], 3 + rankBonusWithin10Percent);
      expect(scores['b'], 2);
      expect(scores['c'], 1);
    });

    test('tied guesses share the higher rank', () {
      // With the +1 smoothing, 49 and 199 are exactly half and double of 99 (+1).
      final scores = rankScores(99, {'a': 49, 'b': 199, 'c': 1000});
      expect(scores['a'], scores['b']);
      expect(scores['a'], 3);
      expect(scores['c'], 1);
    });

    test('adds the bonus for a guess within 10 percent', () {
      final scores = rankScores(1000, {'a': 1090, 'b': 5000});
      expect(scores['a'], 2 + rankBonusWithin10Percent);
      expect(scores['b'], 1);
    });

    test('returns an empty map when nobody guessed', () {
      expect(rankScores(100, {}), isEmpty);
    });
  });

  group('placementPoints (night leaderboard)', () {
    test('awards 5, 3 and 1 to the top three', () {
      final points = placementPoints({'a': 10, 'b': 7, 'c': 4, 'd': 1});
      expect(points, {'a': 5, 'b': 3, 'c': 1, 'd': 0});
    });

    test('ties share the higher placement', () {
      final points = placementPoints({'a': 6, 'b': 6, 'c': 2});
      expect(points['a'], 5);
      expect(points['b'], 5);
      expect(points['c'], 1);
    });

    test('nobody scores when everyone scored zero', () {
      expect(placementPoints({'a': 0, 'b': 0}), {'a': 0, 'b': 0});
    });
  });
}
