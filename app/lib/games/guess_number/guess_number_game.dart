import 'package:flutter/material.dart';

import '../game_context.dart';
import 'everyone_holds_game.dart';
import 'hot_seat_game.dart';

/// Guess the Number is one game with four themes and two formats.
/// The app picks both, so the group never has to choose.
class GuessNumberGame extends StatefulWidget {
  const GuessNumberGame({super.key, required this.ctx});

  final GameContext ctx;

  static const List<String> themeKeys = ['money', 'salary', 'age', 'weight'];

  @override
  State<GuessNumberGame> createState() => _GuessNumberGameState();
}

class _GuessNumberGameState extends State<GuessNumberGame> {
  late final bool _everyoneHolds;
  late final List<String> _themes;

  @override
  void initState() {
    super.initState();
    final rng = widget.ctx.rng;
    // Everyone Holds needs at least four players to have a real hunt.
    _everyoneHolds = widget.ctx.players.length >= 4 && rng.nextDouble() < 0.4;
    _themes = List.of(GuessNumberGame.themeKeys)..shuffle(rng);
  }

  @override
  Widget build(BuildContext context) => _everyoneHolds
      ? EveryoneHoldsGame(ctx: widget.ctx, themeKey: _themes.first)
      : HotSeatGame(ctx: widget.ctx, themeKeys: _themes);
}
