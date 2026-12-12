/// Normal and wild value ranges for one theme in one region.
class ThemeRange {
  const ThemeRange({
    required this.region,
    required this.min,
    required this.max,
    required this.wildMin,
    required this.wildMax,
  });

  final String region;
  final double min;
  final double max;
  final double wildMin;
  final double wildMax;

  factory ThemeRange.fromJson(Map<String, dynamic> json) => ThemeRange(
        region: json['region'] as String,
        min: (json['min'] as num).toDouble(),
        max: (json['max'] as num).toDouble(),
        wildMin: (json['wildMin'] as num).toDouble(),
        wildMax: (json['wildMax'] as num).toDouble(),
      );
}

/// A curated absurd value with its flavour line, e.g. age 250 "You are a jinn."
class ChaosValue {
  const ChaosValue({
    required this.id,
    required this.value,
    required this.relativeTo,
    required this.flavour,
    required this.familySafe,
  });

  final String id;
  final double value;

  /// null = absolute; "min" or "max" = multiply that bound of the region's range.
  final String? relativeTo;
  final String flavour;
  final bool familySafe;

  double resolve(ThemeRange range) => switch (relativeTo) {
        'min' => value * range.min,
        'max' => value * range.max,
        _ => value,
      };

  factory ChaosValue.fromJson(Map<String, dynamic> json) => ChaosValue(
        id: json['id'] as String,
        value: (json['value'] as num).toDouble(),
        relativeTo: json['relativeTo'] as String?,
        flavour: json['flavour'] as String,
        familySafe: (json['familySafe'] as bool?) ?? true,
      );
}

/// What a value measures, which decides how it is formatted.
enum UnitKind {
  currency,
  years,
  weight,

  /// A bare number, e.g. Number Duel's 1 to 100.
  plain;

  static UnitKind parse(String value) => switch (value) {
        'currency' => UnitKind.currency,
        'weight' => UnitKind.weight,
        _ => UnitKind.years,
      };
}

/// A Guess the Number theme: Money, Salary, Age or Weight.
class NumberTheme {
  const NumberTheme({
    required this.key,
    required this.name,
    required this.unitKind,
    required this.logScale,
    required this.reveal,
    required this.intro,
    required this.period,
    required this.ranges,
    required this.chaos,
  });

  final String key;
  final String name;
  final UnitKind unitKind;

  /// Log scale spreads values evenly across magnitudes (Rs 100 to Rs 1 crore).
  final bool logScale;
  final String reveal;
  final String intro;
  final String? period;
  final List<ThemeRange> ranges;
  final List<ChaosValue> chaos;

  /// The range for a region, falling back to the international range.
  ThemeRange rangeFor(String regionCode) {
    for (final r in ranges) {
      if (r.region == regionCode) return r;
    }
    for (final r in ranges) {
      if (r.region == 'INTL') return r;
    }
    return ranges.first;
  }

  /// Words for Everyone Holds hunts: ("richest", "poorest"), ("oldest", "youngest")...
  (String high, String low) get huntWords => switch (key) {
        'money' || 'salary' => ('RICHEST', 'POOREST'),
        'age' => ('OLDEST', 'YOUNGEST'),
        'weight' => ('HEAVIEST', 'LIGHTEST'),
        _ => ('HIGHEST', 'LOWEST'),
      };

  factory NumberTheme.fromJson(Map<String, dynamic> json) => NumberTheme(
        key: json['key'] as String,
        name: json['name'] as String,
        unitKind: UnitKind.parse(json['unitKind'] as String),
        logScale: json['scale'] == 'log',
        reveal: json['reveal'] as String,
        intro: (json['intro'] as String?) ?? '',
        period: json['period'] as String?,
        ranges: [
          // Bundled files carry every region; the API sends one resolved range.
          if (json['ranges'] is List)
            for (final r in json['ranges'] as List) ThemeRange.fromJson(Map<String, dynamic>.from(r as Map)),
          if (json['range'] is Map) ThemeRange.fromJson(Map<String, dynamic>.from(json['range'] as Map)),
        ],
        chaos: [
          for (final c in (json['chaos'] as List? ?? const [])) ChaosValue.fromJson(Map<String, dynamic>.from(c as Map)),
        ],
      );
}
