// Widget tests for the shared building blocks.
//
// This file also stops `flutter create .` from adding its template test,
// which expects a `MyApp` class this project does not have.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_games/app/theme.dart';
import 'package:party_games/widgets/big_button.dart';
import 'package:party_games/widgets/player_avatar.dart';

Widget _host(Widget child) => MaterialApp(theme: AppTheme.dark, home: Scaffold(body: Center(child: child)));

void main() {
  group('BigButton', () {
    testWidgets('calls onPressed when tapped', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_host(BigButton(label: 'Play', onPressed: () => taps++)));

      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();

      expect(taps, 1);
    });

    testWidgets('does nothing when disabled', (tester) async {
      await tester.pumpWidget(_host(const BigButton(label: 'Play', onPressed: null)));

      await tester.tap(find.text('Play'), warnIfMissed: false);
      await tester.pumpAndSettle();

      final opacity = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
      expect(opacity.opacity, lessThan(1));
    });
  });

  group('PlayerAvatar', () {
    testWidgets('shows the upper-case first letter', (tester) async {
      await tester.pumpWidget(_host(const PlayerAvatar(name: 'najam')));
      expect(find.text('N'), findsOneWidget);
    });

    testWidgets('shows ? for a blank name', (tester) async {
      await tester.pumpWidget(_host(const PlayerAvatar(name: '  ')));
      expect(find.text('?'), findsOneWidget);
    });

    test('same name always gets the same colour', () {
      expect(PlayerAvatar.colorFor('Shaheer'), PlayerAvatar.colorFor('Shaheer'));
    });
  });
}
