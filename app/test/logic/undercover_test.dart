import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:oddball/logic/undercover.dart';
import 'package:oddball/models/number_theme.dart';

void main() {
  group('roleCounts', () {
    test('a chosen count is used when the table allows it', () {
      expect(Undercover.roleCounts(8, undercovers: 1, whites: 2), (undercover: 1, mrWhite: 2));
    });

    test('a chosen count is capped so impostors start outnumbered', () {
      // 6 players: at most 2 odd ones out, Mr. White keeps his seat first.
      expect(Undercover.roleCounts(6, undercovers: 3, whites: 1), (undercover: 1, mrWhite: 1));
      expect(Undercover.roleCounts(4, undercovers: 2, whites: 2), (undercover: 0, mrWhite: 1));
    });

    test('zero of both still deals one undercover', () {
      expect(Undercover.roleCounts(5, undercovers: 0, whites: 0), (undercover: 1, mrWhite: 0));
    });

    test('small tables get one undercover and no Mr. White', () {
      expect(Undercover.roleCounts(4), (undercover: 1, mrWhite: 0));
    });
    test('five or six players add Mr. White', () {
      expect(Undercover.roleCounts(5), (undercover: 1, mrWhite: 1));
      expect(Undercover.roleCounts(6), (undercover: 1, mrWhite: 1));
    });
    test('seven or more get two undercover and Mr. White', () {
      expect(Undercover.roleCounts(8), (undercover: 2, mrWhite: 1));
    });
    test('Mr. White can be switched off', () {
      expect(Undercover.roleCounts(6, mrWhite: false), (undercover: 1, mrWhite: 0));
    });
  });

  test('assignRoles deals exactly the counted roles', () {
    final ids = [for (var i = 0; i < 7; i++) 'p$i'];
    final roles = Undercover.assignRoles(ids, Random(3));
    expect(roles.values.where((r) => r == Role.undercover).length, 2);
    expect(roles.values.where((r) => r == Role.mrWhite).length, 1);
    expect(roles.keys.toSet(), ids.toSet());
  });

  group('clueOrder', () {
    final ids = ['a', 'b', 'c', 'd', 'e'];
    final roles = {'a': Role.civilian, 'b': Role.civilian, 'c': Role.mrWhite, 'd': Role.undercover, 'e': Role.civilian};

    test('with the setting off, Mr. White never starts', () {
      for (var seed = 0; seed < 200; seed++) {
        final order = Undercover.clueOrder(ids, roles, WhiteFirst.off, Random(seed));
        expect(order.first, isNot('c'));
        expect(order.toSet(), ids.toSet());
      }
    });

    test('with the setting on, Mr. White always starts', () {
      final order = Undercover.clueOrder(ids, roles, WhiteFirst.on, Random(1));
      expect(order, ['c', 'd', 'e', 'a', 'b']);
    });

    test('random lets anyone start, Mr. White included', () {
      final starters = {for (var seed = 0; seed < 300; seed++) Undercover.clueOrder(ids, roles, WhiteFirst.random, Random(seed)).first};
      expect(starters, contains('c'));
    });
  });

  group('outcome', () {
    final roles = {'a': Role.civilian, 'b': Role.civilian, 'c': Role.civilian, 'w': Role.mrWhite, 'u': Role.undercover};

    test('goes on while civilians outnumber the impostors', () {
      expect(Undercover.outcome(['a', 'b', 'c', 'w', 'u'], roles), isNull);
    });
    test('civilians win when every impostor is out', () {
      expect(Undercover.outcome(['a', 'b', 'c'], roles), Winner.civilians);
    });
    test('impostors win once they are not outnumbered', () {
      expect(Undercover.outcome(['a', 'w', 'u'], roles), Winner.impostors);
    });
  });

  test('scores reward the winning side only', () {
    final roles = {'a': Role.civilian, 'w': Role.mrWhite, 'u': Role.undercover};
    expect(Undercover.scores(roles, Winner.civilians), {'a': 2, 'w': 0, 'u': 0});
    expect(Undercover.scores(roles, Winner.impostors), {'a': 0, 'w': 4, 'u': 4});
    expect(Undercover.scores(roles, Winner.mrWhite), {'a': 0, 'w': 6, 'u': 0});
  });

  group('numberPair', () {
    const range = ThemeRange(region: 'INTL', min: 1000, max: 100000, wildMin: 10, wildMax: 10000000);
    NumberTheme makeTheme(bool log) => NumberTheme(
          key: 'money',
          name: 'Money',
          unitKind: UnitKind.currency,
          logScale: log,
          reveal: 'Your money',
          intro: '',
          period: null,
          ranges: const [range],
          chaos: const [],
        );
    double round(double v) => v.roundToDouble();

    test('log themes: the odd value is about 3x off early in the night', () {
      for (var seed = 0; seed < 50; seed++) {
        final pair = Undercover.numberPair(makeTheme(true), range, 0, Random(seed), round);
        final ratio = max(pair.civilian, pair.undercover) / min(pair.civilian, pair.undercover);
        expect(ratio, closeTo(3, 0.01));
      }
    });

    test('log themes: up to 10x late in the night', () {
      final pair = Undercover.numberPair(makeTheme(true), range, 1, Random(2), round);
      final ratio = max(pair.civilian, pair.undercover) / min(pair.civilian, pair.undercover);
      expect(ratio, closeTo(10, 0.01));
    });

    test('the two values always differ', () {
      for (var seed = 0; seed < 50; seed++) {
        final pair = Undercover.numberPair(makeTheme(false), range, 0.5, Random(seed), round);
        expect(pair.undercover, isNot(pair.civilian));
      }
    });
  });
}
