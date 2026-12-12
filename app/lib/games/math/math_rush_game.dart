import 'dart:async';

import 'package:flutter/material.dart';
import '../../services/sound_service.dart';

import '../../app/theme.dart';
import '../../logic/math_problems.dart';
import '../../widgets/big_button.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/pass_phone.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/press_scale.dart';
import '../game_context.dart';
import '../phase_switcher.dart';

enum _Phase { pass, sprint, done, results }

/// Math Rush (SDLC 4.10): each player gets a 30-second sprint of quick sums,
/// passed round the group. A wrong answer costs a second.
class MathRushGame extends StatefulWidget {
  const MathRushGame({super.key, required this.ctx});

  final GameContext ctx;

  @override
  State<MathRushGame> createState() => _MathRushGameState();
}

class _MathRushGameState extends State<MathRushGame> {
  GameContext get ctx => widget.ctx;

  static const int sprintSeconds = 30;

  late final Map<String, int> _scores = ctx.emptyScores();
  _Phase _phase = _Phase.pass;
  int _player = 0;
  int _correct = 0;
  int _level = 1;

  /// Difficulty (easy .. extra hard) sets where the sums start and how hard they get.
  int get _difficulty => ctx.settings.difficultyOf(ctx.gameKey);
  int get _startLevel => const [1, 1, 2, 3][_difficulty - 1];
  int get _maxLevel => const [2, 3, 3, 3][_difficulty - 1];
  double _left = sprintSeconds.toDouble();
  late MathProblem _problem = MathProblems.next(ctx.rng);
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startSprint() {
    _correct = 0;
    _level = _startLevel;
    _left = sprintSeconds.toDouble();
    _problem = MathProblems.next(ctx.rng, level: _level);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      setState(() => _left -= 0.1);
      if (_left <= 0) _endSprint();
    });
    setState(() => _phase = _Phase.sprint);
  }

  void _endSprint() {
    _timer?.cancel();
    _scores[ctx.players[_player].id] = _correct;
    revealHaptic();
    setState(() => _phase = _Phase.done);
  }

  void _answer(int option) {
    if (_phase != _Phase.sprint) return;
    setState(() {
      if (option == _problem.answer) {
        _correct++;
        playSfx(Sfx.success);
        if (_correct % 4 == 0) _level = (_level + 1).clamp(1, _maxLevel);
      } else {
        _left -= 1;
        playSfx(Sfx.fail);
      }
      _problem = MathProblems.next(ctx.rng, level: _level);
    });
  }

  void _next() {
    if (_player < ctx.players.length - 1) {
      setState(() {
        _player++;
        _phase = _Phase.pass;
      });
    } else {
      setState(() => _phase = _Phase.results);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'Math Rush',
      progress: '${_player + 1} of ${ctx.players.length}',
      child: PhaseSwitcher(phaseKey: '$_phase-$_player', child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = ctx.players[_player].name;
    switch (_phase) {
      case _Phase.pass:
        return PassPhoneGate(name: name, hint: '$sprintSeconds seconds. As many sums as you can.', onReady: _startSprint);
      case _Phase.sprint:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              LinearProgressIndicator(
                value: (_left / sprintSeconds).clamp(0.0, 1.0),
                minHeight: 10,
                backgroundColor: AppColors.surfaceHigh,
                color: _left < 8 ? AppColors.danger : AppColors.primary,
              ),
              const SizedBox(height: 8),
              Text('${_left.clamp(0, sprintSeconds).toStringAsFixed(1)} s   ·   $_correct correct', style: text.titleMedium),
              const Spacer(),
              Text(_problem.question, style: text.displayLarge),
              const Spacer(),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2,
                children: [
                  for (final option in _problem.options)
                    PressScale(
                      onTap: () => _answer(option),
                      semanticsLabel: '$option',
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(20)),
                        child: Text('$option', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      case _Phase.done:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text("Time's up, $name!", style: text.headlineMedium),
              Text('$_correct', style: text.displayLarge?.copyWith(color: AppColors.primaryShade, fontSize: 96)),
              Text('correct answers', style: text.titleMedium),
              const Spacer(),
              BigButton(label: _player < ctx.players.length - 1 ? 'Next player' : 'Results', onPressed: _next),
            ],
          ),
        );
      case _Phase.results:
        final ranked = List.of(ctx.players)..sort((a, b) => (_scores[b.id] ?? 0).compareTo(_scores[a.id] ?? 0));
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text('Fastest brains', style: text.headlineMedium),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: [
                    for (final p in ranked)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
                          child: Row(
                            children: [
                              PlayerAvatar(name: p.name, size: 36),
                              const SizedBox(width: 12),
                              Expanded(child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                              Text('${_scores[p.id]}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primaryShade)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              BigButton(label: 'See results', onPressed: () => ctx.onComplete(_scores)),
            ],
          ),
        );
    }
  }
}
