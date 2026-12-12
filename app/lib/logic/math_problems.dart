import 'dart:math';

/// One quick sum with four answer buttons.
class MathProblem {
  const MathProblem(this.question, this.answer, this.options);

  /// Written left to right with spaces, e.g. "7 + 5" or "6 × 4 - 3".
  final String question;
  final int answer;
  final List<int> options;
}

/// Generates sums for Math Duel and Math Rush. Level rises as players get them right.
class MathProblems {
  static MathProblem next(Random rng, {int level = 1}) {
    int r(int lo, int hi) => lo + rng.nextInt(hi - lo + 1);
    late String question;
    late int answer;
    switch (level.clamp(1, 3)) {
      case 1:
        final a = r(1, 20), b = r(1, 20);
        if (rng.nextBool()) {
          question = '$a + $b';
          answer = a + b;
        } else {
          final big = max(a, b), small = min(a, b);
          question = '$big - $small';
          answer = big - small;
        }
      case 2:
        if (rng.nextBool()) {
          final a = r(2, 12), b = r(2, 12);
          question = '$a × $b';
          answer = a * b;
        } else {
          final a = r(10, 99), b = r(10, 99);
          question = '$a + $b';
          answer = a + b;
        }
      default:
        final a = r(2, 12), b = r(2, 12), c = r(1, 20);
        final product = a * b;
        if (rng.nextBool() || c > product) {
          question = '$a × $b + $c';
          answer = product + c;
        } else {
          question = '$a × $b - $c';
          answer = product - c;
        }
    }
    return MathProblem(question, answer, _options(answer, rng));
  }

  static List<int> _options(int answer, Random rng) {
    final options = <int>{answer};
    // Near misses are harder to rule out at a glance than random numbers.
    final offsets = [1, 2, 3, 10, -1, -2, -3, -10, 5, -5, 11, -11]..shuffle(rng);
    for (final offset in offsets) {
      if (options.length == 4) break;
      final candidate = answer + offset;
      if (candidate >= 0) options.add(candidate);
    }
    var extra = answer + 4;
    while (options.length < 4) {
      options.add(extra++);
    }
    return options.toList()..shuffle(rng);
  }
}
