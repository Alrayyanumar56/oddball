import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../app/theme.dart';
import '../../models/content.dart';
import '../../widgets/big_button.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/pass_phone.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/press_scale.dart';
import '../game_context.dart';
import '../phase_switcher.dart';

enum _Phase { target, pass, ready, running, stopped, roundResult }

/// Stop the Timer (SDLC 4.6): everyone gets the same target time; the clock
/// shows for 1.5 seconds and then disappears. Closest stop wins the round.
class StopTimerGame extends StatefulWidget {
  const StopTimerGame({super.key, required this.ctx});

  final GameContext ctx;

  @override
  State<StopTimerGame> createState() => _StopTimerGameState();
}

class _StopTimerGameState extends State<StopTimerGame> with SingleTickerProviderStateMixin {
  GameContext get ctx => widget.ctx;

  late final int rounds = ctx.rounds;
  /// How long the clock shows before it hides, by difficulty (easy .. extra hard).
  static const List<int> _visibleMs = [3000, 1500, 800, 0];
  Duration get visibleFor => Duration(milliseconds: _visibleMs[ctx.settings.difficultyOf(ctx.gameKey) - 1]);

  late final Map<String, int> _scores = ctx.emptyScores();
  late final Ticker _ticker = createTicker(_onTick);
  final Stopwatch _watch = Stopwatch();

  int _round = 0;
  _Phase _phase = _Phase.target;
  double _targetSeconds = 0;
  int _playerIndex = 0;
  double _shown = 0;
  final Map<String, double> _errors = {};

  @override
  void initState() {
    super.initState();
    _newTarget();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _newTarget() {
    final round = ctx.spice.startRound();
    final tier = round.pickTier(ctx.rng, playerId: 'timer');
    round.finish();
    _targetSeconds = switch (tier) {
      Tier.chaos => ctx.rng.nextBool() ? 0.5 : 30.0,
      Tier.wild => ctx.rng.nextBool() ? 1.5 + ctx.rng.nextDouble() : 18 + ctx.rng.nextInt(5).toDouble(),
      Tier.normal => 3 + (ctx.rng.nextInt(1200) / 100),
    };
    _targetSeconds = (_targetSeconds * 100).roundToDouble() / 100;
    _playerIndex = 0;
    _errors.clear();
    _phase = _Phase.target;
  }

  void _go(_Phase p) => setState(() => _phase = p);

  void _onTick(Duration _) => setState(() => _shown = _watch.elapsedMilliseconds / 1000);

  void _start() {
    _watch
      ..reset()
      ..start();
    _ticker.start();
    _go(_Phase.running);
    tapHaptic();
  }

  void _stop() {
    _watch.stop();
    _ticker.stop();
    final elapsed = _watch.elapsedMilliseconds / 1000;
    _errors[ctx.players[_playerIndex].id] = (elapsed - _targetSeconds).abs();
    _shown = elapsed;
    revealHaptic();
    _go(_Phase.stopped);
  }

  void _afterStop() {
    if (_playerIndex < ctx.players.length - 1) {
      setState(() {
        _playerIndex++;
        _phase = _Phase.pass;
      });
    } else {
      final ordered = _errors.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
      // Closest 3 points, second 2, third 1; a Perfect (within 0.05 s) adds 2.
      for (var i = 0; i < ordered.length; i++) {
        final points = (3 - i).clamp(0, 3) + (ordered[i].value <= 0.05 ? 2 : 0);
        _scores[ordered[i].key] = (_scores[ordered[i].key] ?? 0) + points;
      }
      _go(_Phase.roundResult);
    }
  }

  void _afterRound() {
    if (_round < rounds - 1) {
      setState(() {
        _round++;
        _newTarget();
      });
    } else {
      ctx.onComplete(_scores);
    }
  }

  String _fmt(double seconds) => '${seconds.toStringAsFixed(2)} s';

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'Stop the Timer',
      progress: 'Round ${_round + 1} of $rounds',
      child: PhaseSwitcher(phaseKey: '$_round-$_phase-$_playerIndex', child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final player = ctx.players[_playerIndex];
    switch (_phase) {
      case _Phase.target:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text("This round's target", style: text.titleMedium?.copyWith(color: AppColors.muted)),
              Text(_fmt(_targetSeconds), style: text.displayLarge?.copyWith(color: AppColors.primaryShade)),
              const SizedBox(height: 12),
              Text('Everyone tries to stop the clock exactly here.', textAlign: TextAlign.center, style: text.bodyLarge),
              const Spacer(),
              BigButton(label: 'Start with ${player.name}', onPressed: () => _go(_Phase.ready)),
            ],
          ),
        );
      case _Phase.pass:
        return PassPhoneGate(name: player.name, hint: 'Target: ${_fmt(_targetSeconds)}', onReady: () => _go(_Phase.ready));
      case _Phase.ready:
      case _Phase.running:
        final running = _phase == _Phase.running;
        final visible = !running || _shown * 1000 < visibleFor.inMilliseconds;
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text('Target ${_fmt(_targetSeconds)}', style: text.titleLarge),
              const Spacer(),
              AnimatedOpacity(
                opacity: visible ? 1 : 0,
                duration: Motion.of(context, const Duration(milliseconds: 400)),
                child: Text(_fmt(_shown), style: text.displayLarge),
              ),
              if (running && !visible) Text('Counting in your head...', style: text.bodyMedium),
              const Spacer(),
              PressScale(
                onTap: running ? _stop : _start,
                semanticsLabel: running ? 'Stop' : 'Start',
                child: Container(
                  width: 200,
                  height: 200,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: running ? AppColors.danger : AppColors.primary),
                  child: Text(running ? 'STOP' : 'START',
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: running ? AppColors.ivory : AppColors.onPrimary)),
                ),
              ),
              const Spacer(),
            ],
          ),
        );
      case _Phase.stopped:
        final error = _errors[player.id]!;
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text('${player.name} stopped at', style: text.titleMedium),
              Text(_fmt(_shown), style: text.displayLarge?.copyWith(color: AppColors.primaryShade)),
              const SizedBox(height: 8),
              Text(error <= 0.05 ? 'PERFECT!' : '${_fmt(error)} off', style: text.headlineMedium),
              const Spacer(),
              BigButton(label: _playerIndex < ctx.players.length - 1 ? 'Next player' : 'Round results', onPressed: _afterStop),
            ],
          ),
        );
      case _Phase.roundResult:
        final ordered = _errors.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text('Closest to ${_fmt(_targetSeconds)}', style: text.headlineMedium),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: ordered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      children: [
                        PlayerAvatar(name: ctx.names[ordered[i].key] ?? '?', size: 36),
                        const SizedBox(width: 12),
                        Expanded(child: Text(ctx.names[ordered[i].key] ?? '?', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                        Text('${_fmt(ordered[i].value)} off', style: const TextStyle(color: AppColors.muted)),
                      ],
                    ),
                  ),
                ),
              ),
              BigButton(label: _round < rounds - 1 ? 'Next round' : 'See results', onPressed: _afterRound),
            ],
          ),
        );
    }
  }
}
