import 'package:flutter/material.dart';

import 'game_catalog.dart';
import 'game_context.dart';
import 'guess_it/guess_it_game.dart';
import 'guess_number/guess_number_game.dart';
import 'math/math_duel_game.dart';
import 'math/math_rush_game.dart';
import 'number_duel/number_duel_game.dart';
import 'odd_one_out/odd_one_out_game.dart';
import 'poison/poison_game.dart';
import 'reverse_audio/reverse_audio_game.dart';
import 'stop_timer/stop_timer_game.dart';
import 'word_chain/word_chain_game.dart';

/// Builds the widget for a game key. Several games share one engine:
/// Word Chain and Word Chain Duel, Poison Pass and Don't Eat the Poison.
Widget buildGame(GameContext ctx) => switch (ctx.gameKey) {
      GameCatalog.guessNumber => GuessNumberGame(ctx: ctx),
      GameCatalog.guessIt => GuessItGame(ctx: ctx),
      GameCatalog.oddOneOut => OddOneOutGame(ctx: ctx),
      GameCatalog.reverseAudio => ReverseAudioGame(ctx: ctx),
      GameCatalog.stopTimer => StopTimerGame(ctx: ctx),
      GameCatalog.wordChain || GameCatalog.wordChainDuel => WordChainGame(ctx: ctx),
      GameCatalog.poisonPass || GameCatalog.dontEatPoison => PoisonGame(ctx: ctx),
      GameCatalog.mathRush => MathRushGame(ctx: ctx),
      GameCatalog.numberDuel => NumberDuelGame(ctx: ctx),
      GameCatalog.mathDuel => MathDuelGame(ctx: ctx),
      _ => GuessNumberGame(ctx: ctx),
    };
