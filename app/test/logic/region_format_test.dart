import 'package:flutter_test/flutter_test.dart';
import 'package:oddball/logic/region_format.dart';
import 'package:oddball/models/number_theme.dart';
import 'package:oddball/models/region.dart';

const pk = Region(
  code: 'PK',
  name: 'Pakistan',
  currencySymbol: 'Rs',
  currencyCode: 'PKR',
  numberStyle: 'lakh',
  unitSystem: 'metric',
  defaultLocale: 'en',
);
const us = Region(
  code: 'US',
  name: 'United States',
  currencySymbol: r'$',
  currencyCode: 'USD',
  numberStyle: 'western',
  unitSystem: 'imperial',
  defaultLocale: 'en',
);

void main() {
  test('groups digits the western way', () {
    expect(groupDigits(1234567, lakhStyle: false), '1,234,567');
    expect(groupDigits(999, lakhStyle: false), '999');
  });

  test('groups digits the lakh way', () {
    expect(groupDigits(1234567, lakhStyle: true), '12,34,567');
    expect(groupDigits(100000, lakhStyle: true), '1,00,000');
  });

  test('formats small money with grouping and the region symbol', () {
    expect(formatValue(4700, UnitKind.currency, pk), 'Rs 4,700');
    expect(formatValue(4700, UnitKind.currency, us), r'$4,700');
  });

  test('puts a minus in front of negative values', () {
    expect(formatValue(-1, UnitKind.years, pk), '-1 year');
    expect(formatValue(-500, UnitKind.currency, pk), '-Rs 500');
  });

  test('formats large money in lakh and crore for lakh regions', () {
    expect(formatValue(150000, UnitKind.currency, pk), 'Rs 1.5 lakh');
    expect(formatValue(25000000, UnitKind.currency, pk), 'Rs 2.5 crore');
    expect(formatValue(3000000000, UnitKind.currency, pk), 'Rs 3 arab');
  });

  test('formats large money in million and billion for western regions', () {
    expect(formatValue(2500000, UnitKind.currency, us), r'$2.5 million');
    expect(formatValue(7000000000, UnitKind.currency, us), r'$7 billion');
  });

  test('keeps cents for money under one', () {
    expect(formatValue(0.5, UnitKind.currency, pk), 'Rs 0.50');
    expect(formatValue(0, UnitKind.currency, us), r'$0');
  });

  test('formats ages, including absurd ones', () {
    expect(formatValue(34, UnitKind.years, pk), '34 years');
    expect(formatValue(1, UnitKind.years, pk), '1 year');
    expect(formatValue(4500000000, UnitKind.years, pk), '4.5 billion years');
  });

  test('formats weight in kg or lb by region', () {
    expect(formatValue(72, UnitKind.weight, pk), '72 kg');
    expect(formatValue(72, UnitKind.weight, us), '159 lb');
    expect(formatValue(0.3, UnitKind.weight, pk), '0.3 kg');
  });

  test('plain numbers are just grouped digits', () {
    expect(formatValue(42, UnitKind.plain, pk), '42');
    expect(formatValue(1000, UnitKind.plain, us), '1,000');
  });

  test('magnitude keys match the region', () {
    expect(magnitudeKeys(pk).map((m) => m.label), ['thousand', 'lakh', 'crore']);
    expect(magnitudeKeys(us).map((m) => m.label), ['K', 'M', 'B']);
  });
}
