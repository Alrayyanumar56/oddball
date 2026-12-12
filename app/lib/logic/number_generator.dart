import 'dart:math';

import '../models/content.dart';
import '../models/number_theme.dart';

/// One secret value dealt to a player.
class GeneratedValue {
  const GeneratedValue(this.value, this.tier, [this.flavour]);

  final double value;
  final Tier tier;

  /// Only chaos values carry one, e.g. "You are a jinn."
  final String? flavour;
}

/// Generates Guess the Number values (SDLC section 5.3). Numbers are generated,
/// not stored, so they never run out.
class NumberGenerator {
  /// Minimum ratio between any two values in an Everyone Holds round.
  static const double spreadRatio = 3;

  static GeneratedValue generate(
    NumberTheme theme,
    ThemeRange range,
    Tier tier,
    Random rng, {
    bool familySafe = false,
  }) {
    switch (tier) {
      case Tier.chaos:
        final pool = theme.chaos.where((c) => !familySafe || c.familySafe).toList();
        if (pool.isEmpty) return generate(theme, range, Tier.wild, rng, familySafe: familySafe);
        final pick = pool[rng.nextInt(pool.length)];
        // The number is the joke; a flavour line is optional and shown only when written.
        return GeneratedValue(pick.resolve(range), Tier.chaos, pick.flavour.isEmpty ? null : pick.flavour);
      case Tier.wild:
        final low = rng.nextBool();
        final from = low ? range.wildMin : range.max;
        final to = low ? range.min : range.wildMax;
        return GeneratedValue(humanRound(_between(from, to, theme.logScale, rng), theme.unitKind), Tier.wild);
      case Tier.normal:
        return GeneratedValue(
          humanRound(_between(range.min, range.max, theme.logScale, rng), theme.unitKind),
          Tier.normal,
        );
    }
  }

  /// Deals one value per player for Everyone Holds, keeping them far enough
  /// apart that "who is the richest?" can actually be worked out.
  static List<GeneratedValue> generateSpread(
    NumberTheme theme,
    ThemeRange range,
    List<Tier> tiers,
    Random rng, {
    bool familySafe = false,
  }) {
    final dealt = <GeneratedValue>[];
    final linearGap = (range.max - range.min) / (tiers.length * 2);
    for (final tier in tiers) {
      GeneratedValue candidate = generate(theme, range, tier, rng, familySafe: familySafe);
      for (var attempt = 0; attempt < 80; attempt++) {
        final farEnough = dealt.every((d) => theme.logScale
            ? _ratio(candidate.value, d.value) >= spreadRatio
            : (candidate.value - d.value).abs() >= linearGap);
        if (farEnough) break;
        candidate = generate(theme, range, tier, rng, familySafe: familySafe);
      }
      dealt.add(candidate);
    }
    return dealt;
  }

  /// Rounds to numbers a person would actually say: 4,713 becomes 4,700.
  static double humanRound(double value, UnitKind kind) {
    switch (kind) {
      case UnitKind.years:
      case UnitKind.plain:
        return max(0.0, value.roundToDouble());
      case UnitKind.weight:
        return value < 10 ? (value * 10).roundToDouble() / 10 : value.roundToDouble();
      case UnitKind.currency:
        if (value <= 0) return 0;
        if (value < 1) return (value * 100).roundToDouble() / 100;
        if (value < 100) return value.roundToDouble();
        // Two significant figures.
        final magnitude = pow(10, (log(value) / ln10).floor() - 1).toDouble();
        return (value / magnitude).roundToDouble() * magnitude;
    }
  }

  static double _between(double from, double to, bool logScale, Random rng) {
    final u = rng.nextDouble();
    if (logScale && from > 0 && to > 0) {
      return exp(log(from) + u * (log(to) - log(from)));
    }
    return from + u * (to - from);
  }

  static double _ratio(double a, double b) {
    final small = min(a.abs(), b.abs());
    final large = max(a.abs(), b.abs());
    if (small == 0) return large == 0 ? 1 : double.infinity;
    return large / small;
  }
}
