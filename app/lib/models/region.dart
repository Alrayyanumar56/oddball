/// Formatting rules for one country (from content/packs/regions.json).
class Region {
  const Region({
    required this.code,
    required this.name,
    required this.currencySymbol,
    required this.currencyCode,
    required this.numberStyle,
    required this.unitSystem,
    required this.defaultLocale,
  });

  final String code;
  final String name;
  final String currencySymbol;
  final String currencyCode;

  /// "lakh" (1,00,000 and crore) or "western" (100,000 and K/M/B).
  final String numberStyle;

  /// "metric" (kg) or "imperial" (lb).
  final String unitSystem;
  final String defaultLocale;

  bool get usesLakh => numberStyle == 'lakh';
  bool get usesPounds => unitSystem == 'imperial';

  static const international = Region(
    code: 'INTL',
    name: 'International',
    currencySymbol: r'$',
    currencyCode: 'USD',
    numberStyle: 'western',
    unitSystem: 'metric',
    defaultLocale: 'en',
  );

  factory Region.fromJson(Map<String, dynamic> json) => Region(
        code: json['code'] as String,
        name: json['name'] as String,
        currencySymbol: json['currencySymbol'] as String,
        currencyCode: json['currencyCode'] as String,
        numberStyle: json['numberStyle'] as String,
        unitSystem: json['unitSystem'] as String,
        defaultLocale: (json['defaultLocale'] as String?) ?? 'en',
      );
}
