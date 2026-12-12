import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_games/logic/math_problems.dart';

int evaluate(String question) {
  final parts = question.split(' ');
  var total = int.parse(parts[0]);
  for (var i = 1; i < parts.length; i += 2) {
    final n = int.parse(parts[i + 1]);
    switch (parts[i]) {
      case '+':
        total += n;
      case '-':
        total -= n;
      case '×':
        total *= n;
    }
  }
  return total;
}

void main() {
  test('every problem has the right answer among four different options', () {
    final rng = Random(31);
    for (var level = 1; level <= 3; level++) {
      for (var i = 0; i < 300; i++) {
        final p = MathProblems.next(rng, level: level);
        expect(evaluate(p.question), p.answer, reason: p.question);
        expect(p.options, contains(p.answer));
        expect(p.options.toSet().length, 4);
        expect(p.options.every((o) => o >= 0), isTrue);
      }
    }
  });

  test('level one stays small', () {
    final rng = Random(32);
    for (var i = 0; i < 300; i++) {
      expect(MathProblems.next(rng, level: 1).answer, lessThanOrEqualTo(40));
    }
  });
}
