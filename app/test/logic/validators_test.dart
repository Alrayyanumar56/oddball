import 'package:flutter_test/flutter_test.dart';
import 'package:party_games/logic/validators.dart';

void main() {
  group('player names', () {
    test('accepts a normal new name', () {
      expect(Validators.playerName('Sara', ['Ali']), isNull);
    });

    test('rejects an empty name', () {
      expect(Validators.playerName('   ', []), isNotNull);
    });

    test('rejects a name over 16 characters', () {
      expect(Validators.playerName('A' * 17, []), isNotNull);
    });

    test('rejects a duplicate, ignoring case and spaces', () {
      expect(Validators.playerName(' sara ', ['Sara']), isNotNull);
    });
  });

  group('player count', () {
    test('needs at least 2 and at most 12', () {
      expect(Validators.playerCount(1), isNotNull);
      expect(Validators.playerCount(2), isNull);
      expect(Validators.playerCount(12), isNull);
      expect(Validators.playerCount(13), isNotNull);
    });
  });

  group('custom packs', () {
    test('needs a name', () {
      expect(Validators.packName(''), isNotNull);
      expect(Validators.packName('Uni friends'), isNull);
      expect(Validators.packName('x' * 41), isNotNull);
    });

    test('needs at least five different words', () {
      expect(Validators.packWords(['a', 'b', 'c', 'd']), isNotEmpty);
      expect(Validators.packWords(['Canteen', 'Viva', 'Quiz', 'Hostel', 'Exam']), isEmpty);
    });

    test('rejects duplicates and long words', () {
      expect(Validators.packWords(['Viva', 'viva', 'Quiz', 'Hostel', 'Exam']), isNotEmpty);
      expect(Validators.packWords(['x' * 31, 'Viva', 'Quiz', 'Hostel', 'Exam']), isNotEmpty);
    });
  });
}
