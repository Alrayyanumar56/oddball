import '../models/number_theme.dart';
import '../models/region.dart';

/// Groups an integer's digits: 1,234,567 (western) or 12,34,567 (lakh).
String groupDigits(num value, {required bool lakhStyle}) {
  final negative = value < 0;
  final digits = value.abs().round().toString();
  String grouped;
  if (digits.length <= 3) {
    grouped = digits;
  } else if (!lakhStyle) {
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    grouped = buffer.toString();
  } else {
    // Last three digits, then groups of two: 12,34,567.
    final head = digits.substring(0, digits.length - 3);
    final tail = digits.substring(digits.length - 3);
    final buffer = StringBuffer();
    for (var i = 0; i < head.length; i++) {
      if (i > 0 && (head.length - i) % 2 == 0) buffer.write(',');
      buffer.write(head[i]);
    }
    grouped = '$buffer,$tail';
  }
  return negative ? '-$grouped' : grouped;
}

/// 1.5, 2, 12.25: at most two decimals, trailing zeros removed.
String _trim(double value) {
  if (value >= 100) return value.round().toString();
  final text = value.toStringAsFixed(2);
  return text.contains('.') ? text.replaceFirst(RegExp(r'\.?0+$'), '') : text;
}

/// Large numbers as words: "2.5 crore", "7 billion". Returns null when grouping reads better.
String? _words(double value, {required bool lakhStyle}) {
  if (lakhStyle) {
    if (value >= 1e11) return '${_trim(value / 1e11)} kharab';
    if (value >= 1e9) return '${_trim(value / 1e9)} arab';
    if (value >= 1e7) return '${_trim(value / 1e7)} crore';
    if (value >= 1e5) return '${_trim(value / 1e5)} lakh';
    return null;
  }
  if (value >= 1e12) return '${_trim(value / 1e12)} trillion';
  if (value >= 1e9) return '${_trim(value / 1e9)} billion';
  if (value >= 1e6) return '${_trim(value / 1e6)} million';
  return null;
}

String _currency(double value, Region region) {
  final symbol = region.currencySymbol;
  final gap = symbol.length > 1 ? ' ' : '';
  String amount;
  if (value == 0) {
    amount = '0';
  } else if (value < 1) {
    amount = value.toStringAsFixed(2);
  } else {
    amount = _words(value, lakhStyle: region.usesLakh) ?? groupDigits(value, lakhStyle: region.usesLakh);
  }
  return '$symbol$gap$amount';
}

String _years(double value) {
  final words = _words(value, lakhStyle: false);
  if (words != null) return '$words years';
  final whole = value.round();
  return whole == 1 ? '1 year' : '${groupDigits(whole, lakhStyle: false)} years';
}

String _weight(double kg, Region region) {
  final value = region.usesPounds ? kg * 2.20462 : kg;
  final unit = region.usesPounds ? 'lb' : 'kg';
  final words = _words(value, lakhStyle: false);
  if (words != null) return '$words $unit';
  if (value < 10) return '${_trim(value)} $unit';
  return '${groupDigits(value.round(), lakhStyle: false)} $unit';
}

/// Formats a Guess the Number value for the group's region.
/// Negative values (an age of -1 is a real chaos card) get a leading minus.
String formatValue(double value, UnitKind kind, Region region) {
  if (value < 0) return '-${formatValue(-value, kind, region)}';
  return switch (kind) {
    UnitKind.currency => _currency(value, region),
    UnitKind.years => _years(value),
    UnitKind.weight => _weight(value, region),
    UnitKind.plain => groupDigits(value, lakhStyle: region.usesLakh),
  };
}

/// A keypad shortcut that multiplies the typed number.
class Magnitude {
  const Magnitude(this.label, this.factor);
  final String label;
  final double factor;
}

/// Keypad shortcuts in the region's own words, so a guess of "2 crore" is two taps.
List<Magnitude> magnitudeKeys(Region region) => region.usesLakh
    ? const [Magnitude('thousand', 1e3), Magnitude('lakh', 1e5), Magnitude('crore', 1e7)]
    : const [Magnitude('K', 1e3), Magnitude('M', 1e6), Magnitude('B', 1e9)];
