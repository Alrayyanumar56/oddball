import 'dart:math';

// Scoring rules shared by the games (SDLC sections 4.1 and 4.2).

/// Extra points for a Hot Seat guess within 10% of the real value.
const int rankBonusWithin10Percent = 2;

/// Night points for 1st, 2nd and 3rd place in a block.
const List<int> placementTable = [5, 3, 1];

/// How far a guess is from the real value, on a ratio scale.
///
/// Guessing double and guessing half are equally wrong, and a chaos-sized
/// value (age 250, Rs 10 arab) cannot swamp everyone else's distance.
/// Each value is mapped to sign × ln(|x| + 1): the `+ 1` keeps zero defined, and
/// keeping the sign means a guess of 1 is not "exact" for a value of -1.
double guessDistance(double guess, double actual) => (_signedLog(guess) - _signedLog(actual)).abs();

double _signedLog(double x) => x.sign * log(x.abs() + 1);

/// Hot Seat scoring: with N guessers, the closest guess gets N points, the next
/// N - 1, down to 1 for the farthest. Tied guesses share the higher rank's points.
/// A guess within 10% of the real value earns [rankBonusWithin10Percent] on top.
Map<String, int> rankScores(double actual, Map<String, double> guesses) {
  if (guesses.isEmpty) return {};
  final ordered = guesses.entries.toList()
    ..sort((x, y) => guessDistance(x.value, actual).compareTo(guessDistance(y.value, actual)));

  final scores = <String, int>{};
  final n = ordered.length;
  var rankPoints = n;
  double? previousDistance;
  for (var i = 0; i < ordered.length; i++) {
    final distance = guessDistance(ordered[i].value, actual);
    if (previousDistance == null || (distance - previousDistance).abs() > 1e-9) {
      rankPoints = n - i;
    }
    previousDistance = distance;
    final within10 = actual == 0 ? ordered[i].value == 0 : (ordered[i].value - actual).abs() <= actual.abs() * 0.1;
    scores[ordered[i].key] = rankPoints + (within10 ? rankBonusWithin10Percent : 0);
  }
  return scores;
}

/// Turns a block's raw scores into night points: 1st 5, 2nd 3, 3rd 1.
/// Ties share the higher placement; a raw score of zero never places.
Map<String, int> placementPoints(Map<String, int> rawScores) {
  final ordered = rawScores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final result = {for (final id in rawScores.keys) id: 0};
  var place = 0;
  int? previous;
  for (var i = 0; i < ordered.length; i++) {
    final entry = ordered[i];
    if (previous == null || entry.value != previous) place = i;
    previous = entry.value;
    if (entry.value <= 0) continue;
    if (place < placementTable.length) result[entry.key] = placementTable[place];
  }
  return result;
}
