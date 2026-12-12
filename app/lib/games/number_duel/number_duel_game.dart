import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../models/content.dart';
import '../../models/number_theme.dart';
import '../../widgets/big_button.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/number_keypad.dart';
import '../../widgets/pass_phone.dart';
import '../../widgets/press_scale.dart';
import '../game_context.dart';
import '../phase_switcher.dart';

enum _Phase { passSet, setSecret, passGuess, guess, feedback, end }

/// Number Duel (SDLC 4.9), the Blaise car format: each player hides a number,
/// then both take turns guessing the other's with higher-or-lower hints.
class NumberDuelGame extends StatefulWidget {
  const NumberDuelGame({super.key, required this.ctx});

  final GameContext ctx;

  @override
  State<NumberDuelGame> createState() => _NumberDuelGameState();
}

class _NumberDuelGameState extends State<NumberDuelGame> {
  GameContext get ctx => widget.ctx;

  late final int _max;
  final Map<String, int> _secrets = {};
  final Map<String, int> _attempts = {};
  _Phase _phase = _Phase.passSet;
  int _setter = 0;
  int _guesser = 0;
  int? _lastGuess;
  String? _feedback;
  String? _winnerId;
  String? _error;

  @override
  void initState() {
    super.initState();
    final round = ctx.spice.startRound();
    final tier = round.pickTier(ctx.rng, playerId: 'duel');
    round.finish();
    // Now and then the range jumps from 100 to 1,000.
    _max = tier == Tier.normal ? 100 : 1000;
    _guesser = ctx.rng.nextInt(2);
  }

  void _go(_Phase phase) => setState(() => _phase = phase);

  String get _setterName => ctx.players[_setter].name;
  String get _guesserName => ctx.players[_guesser].name;
  String get _opponentId => ctx.players[1 - _guesser].id;

  void _setSecret(double value) {
    final n = value.round();
    if (n < 1 || n > _max) {
      setState(() => _error = 'Pick a whole number from 1 to $_max.');
      return;
    }
    _secrets[ctx.players[_setter].id] = n;
    _error = null;
    if (_setter == 0) {
      setState(() {
        _setter = 1;
        _phase = _Phase.passSet;
      });
    } else {
      _go(_Phase.passGuess);
    }
  }

  void _makeGuess(double value) {
    final n = value.round();
    final me = ctx.players[_guesser].id;
    _attempts[me] = (_attempts[me] ?? 0) + 1;
    final target = _secrets[_opponentId]!;
    setState(() {
      _lastGuess = n;
      if (n == target) {
        _winnerId = me;
        _phase = _Phase.end;
      } else {
        _feedback = n < target ? 'HIGHER' : 'LOWER';
        _phase = _Phase.feedback;
      }
    });
    revealHaptic();
  }

  void _afterFeedback() {
    setState(() {
      _guesser = 1 - _guesser;
      _phase = _Phase.passGuess;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'Number Duel',
      progress: '1 to $_max',
      child: PhaseSwitcher(phaseKey: '$_phase-$_setter-$_guesser-${_attempts.values.fold<int>(0, (a, b) => a + b)}', child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final unit = UnitKind.years; // plain numbers: the keypad's years format shows digits only
    switch (_phase) {
      case _Phase.passSet:
        return PassPhoneGate(name: _setterName, hint: 'Pick a secret number from 1 to $_max.', onReady: () => _go(_Phase.setSecret));
      case _Phase.setSecret:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              PhaseHeader(title: 'Your secret number', body: _error ?? 'From 1 to $_max.'),
              const SizedBox(height: 12),
              NumberKeypad(region: ctx.region, unitKind: unit, submitLabel: 'Hide it', onSubmit: _setSecret),
            ],
          ),
        );
      case _Phase.passGuess:
        return PassPhoneGate(name: _guesserName, hint: "Your turn to guess the other player's number.", onReady: () => _go(_Phase.guess));
      case _Phase.guess:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              PhaseHeader(
                title: "$_guesserName's guess",
                body: _lastGuess == null ? 'From 1 to $_max.' : 'Your last hint still counts. Keep narrowing it down.',
              ),
              const SizedBox(height: 12),
              NumberKeypad(region: ctx.region, unitKind: unit, submitLabel: 'Guess', onSubmit: _makeGuess),
            ],
          ),
        );
      case _Phase.feedback:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text('$_lastGuess is too ${_feedback == 'HIGHER' ? 'low' : 'high'}', style: text.titleLarge),
              Text(_feedback!, style: text.displayLarge?.copyWith(color: AppColors.primary)),
              const Spacer(),
              BigButton(label: 'Pass the phone', onPressed: _afterFeedback),
            ],
          ),
        );
      case _Phase.end:
        final winnerName = ctx.names[_winnerId] ?? '';
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text('$winnerName cracked it!', textAlign: TextAlign.center, style: text.displayMedium?.copyWith(color: AppColors.primary)),
              const SizedBox(height: 12),
              Text('in ${_attempts[_winnerId]} guesses', style: text.titleLarge),
              const SizedBox(height: 24),
              for (final p in ctx.players)
                Text("${p.name}'s number was ${_secrets[p.id]}", style: text.bodyLarge),
              const Spacer(),
              BigButton(
                label: 'See results',
                onPressed: () => ctx.onComplete({for (final p in ctx.players) p.id: p.id == _winnerId ? 3 : 0}),
              ),
            ],
          ),
        );
    }
  }
}
