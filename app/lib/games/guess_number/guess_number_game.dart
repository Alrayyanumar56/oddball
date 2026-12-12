import 'package:flutter/material.dart';

import '../../widgets/big_button.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/option_chips.dart';
import '../game_context.dart';
import 'everyone_holds_game.dart';
import 'hot_seat_game.dart';

/// Guess the Number is one game with four themes and two formats.
/// The start card offers a theme with "Mix" already picked, so a group can
/// change it with one tap or just press Start. The format is chosen for them.
class GuessNumberGame extends StatefulWidget {
  const GuessNumberGame({super.key, required this.ctx});

  final GameContext ctx;

  static const List<String> themeKeys = ['money', 'salary', 'age', 'weight'];

  @override
  State<GuessNumberGame> createState() => _GuessNumberGameState();
}

class _GuessNumberGameState extends State<GuessNumberGame> {
  late final bool _everyoneHolds;
  String _choice = 'mix';
  List<String>? _themes;

  @override
  void initState() {
    super.initState();
    // Everyone Holds needs at least four players to have a real hunt.
    _everyoneHolds = widget.ctx.players.length >= 4 && widget.ctx.rng.nextDouble() < 0.4;
  }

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
            Text(
              _everyoneHolds ? 'Everyone gets a number. Find out who has what.' : 'One of you gets a number. Everyone else hunts it.',
              style: text.headlineMedium,
            ),
            const SizedBox(height: 28),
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
