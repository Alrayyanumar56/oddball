import 'package:flutter/material.dart';

import '../../widgets/big_button.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/option_chips.dart';
import '../game_context.dart';
import 'everyone_holds_game.dart';
import 'hot_seat_game.dart';

/// Guess the Number is one game with four themes and two formats.
/// The start card offers both choices with sensible picks already made, so a
/// group can change them with one tap each or just press Start.
class GuessNumberGame extends StatefulWidget {
  const GuessNumberGame({super.key, required this.ctx});

  final GameContext ctx;

  static const List<String> themeKeys = ['money', 'salary', 'age', 'weight'];

  @override
  State<GuessNumberGame> createState() => _GuessNumberGameState();
}

class _GuessNumberGameState extends State<GuessNumberGame> {
  /// Everyone Holds needs at least three players: one asks, two answer.
  late final bool _canEveryoneHold = widget.ctx.players.length >= 3;
  bool _everyoneHolds = false;
  String _choice = 'mix';
  List<String>? _themes;

  void _start() {
    final themes = _choice == 'mix'
        ? (List.of(GuessNumberGame.themeKeys)..shuffle(widget.ctx.rng))
        : [_choice];
    setState(() => _themes = themes);
  }

  @override
  Widget build(BuildContext context) {
    final themes = _themes;
    if (themes != null) {
      return _everyoneHolds
          ? EveryoneHoldsGame(ctx: widget.ctx, themeKey: themes.first)
          : HotSeatGame(ctx: widget.ctx, themeKeys: themes);
    }
    final text = Theme.of(context).textTheme;
    return GameScaffold(
      title: 'Guess the Number',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pick how you play', style: text.headlineMedium),
            const SizedBox(height: 24),
            if (_canEveryoneHold) ...[
              OptionChips<bool>(
                label: 'Format',
                options: const {false: 'One holds, all guess', true: 'Everyone holds'},
                value: _everyoneHolds,
                onChanged: (v) => setState(() => _everyoneHolds = v),
              ),
              const SizedBox(height: 8),
              Text(
                _everyoneHolds
                    ? 'Everyone gets a secret number. Ask questions, compare answers, hunt the highest or lowest.'
                    : 'One of you gets a secret number. Everyone else asks questions and guesses it.',
                style: text.bodyMedium,
              ),
              const SizedBox(height: 28),
            ],
            OptionChips<String>(
              label: 'Theme',
              options: const {'mix': 'Mix', 'money': 'Money', 'salary': 'Salary', 'age': 'Age', 'weight': 'Weight'},
              value: _choice,
              onChanged: (v) => setState(() => _choice = v),
            ),
            const SizedBox(height: 36),
            BigButton(label: 'Start', icon: Icons.play_arrow_rounded, onPressed: _start),
          ],
        ),
      ),
    );
  }
}
