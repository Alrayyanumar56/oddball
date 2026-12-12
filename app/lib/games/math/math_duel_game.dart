import 'dart:async';

import 'package:flutter/material.dart';
import '../../services/sound_service.dart';

import '../../app/theme.dart';
import '../../logic/math_problems.dart';
import '../../widgets/big_button.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/press_scale.dart';
import '../game_context.dart';

/// Math Duel (SDLC 4.10): the phone lies flat between two players, each with
/// half the screen facing them. Same sum on both halves; first correct tap scores.
class MathDuelGame extends StatefulWidget {
  const MathDuelGame({super.key, required this.ctx});

  final GameContext ctx;

  @override
  State<MathDuelGame> createState() => _MathDuelGameState();
}

class _MathDuelGameState extends State<MathDuelGame> {
  GameContext get ctx => widget.ctx;

  static const int target = 10;
  static const Duration lockout = Duration(seconds: 1);

  final List<int> _score = [0, 0];
  final List<bool> _locked = [false, false];
  late MathProblem _problem = MathProblems.next(ctx.rng);
  int? _lastWinner;
  bool _over = false;

  /// Difficulty (easy .. extra hard) shifts the starting level; sums still get harder as you score.
  int get _level {
    final base = const [1, 1, 2, 3][ctx.settings.difficultyOf(ctx.gameKey) - 1];
    final cap = ctx.settings.difficultyOf(ctx.gameKey) == 1 ? 2 : 3;
    return (base + (_score[0] + _score[1]) ~/ 6).clamp(1, cap);
  }

  void _tap(int player, int option) {
    if (_over || _locked[player]) return;
    if (option == _problem.answer) {
      revealHaptic();
      playSfx(Sfx.success);
      setState(() {
        _score[player]++;
        _lastWinner = player;
        _over = _score[player] >= target;
        if (!_over) _problem = MathProblems.next(ctx.rng, level: _level);
      });
    } else {
      setState(() => _locked[player] = true);
      Timer(lockout, () {
        if (mounted) setState(() => _locked[player] = false);
      });
    }
  }

  Widget _half(int player) {
    final name = ctx.players[player].name;
    return Container(
      color: player == 0 ? AppColors.surface : AppColors.background,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('$name  ${_score[player]} / $target', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          AnimatedOpacity(
            opacity: _locked[player] ? 0.3 : 1,
            duration: Motion.of(context, Motion.quick),
            child: Text(_problem.question, style: Theme.of(context).textTheme.displayMedium),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final option in _problem.options)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: PressScale(
                      onTap: () => _tap(player, option),
                      semanticsLabel: '$option',
                      child: Container(
                        height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _locked[player] ? AppColors.outline : AppColors.surfaceHigh,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text('$option', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (_lastWinner == player)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Point!', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w800)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'Math Duel',
      progress: 'First to $target',
      child: _over
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Spacer(),
                  Text('${ctx.players[_lastWinner!].name} wins!',
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(color: AppColors.primaryShade)),
                  Text('${_score[0]} : ${_score[1]}', style: Theme.of(context).textTheme.headlineMedium),
                  const Spacer(),
                  BigButton(
                    label: 'See results',
                    onPressed: () => ctx.onComplete({
                      ctx.players[0].id: _score[0],
                      ctx.players[1].id: _score[1],
                    }),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // The top half is upside down so it faces the player across the table.
                Expanded(child: RotatedBox(quarterTurns: 2, child: _half(1))),
                Container(height: 3, color: AppColors.primary),
                Expanded(child: _half(0)),
              ],
            ),
    );
  }
}
