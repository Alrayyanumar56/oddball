import '../../logic/region_format.dart';
import '../../models/number_theme.dart';
import '../../models/region.dart';

/// "Rs 85,000 a month", "34 years", "72 kg".
String numberText(double value, NumberTheme theme, Region region) {
  final base = formatValue(value, theme.unitKind, region);
  return theme.period == null ? base : '$base ${theme.period}';
}
