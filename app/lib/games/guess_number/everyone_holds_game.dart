import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../logic/number_generator.dart';
import '../../logic/scoring.dart';
import '../../models/content.dart';
import '../../models/number_theme.dart';
import '../../models/player.dart';
import '../../widgets/big_button.dart';
import '../../widgets/count_up_text.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/number_keypad.dart';
import '../../widgets/pass_phone.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/press_scale.dart';
import '../game_context.dart';
import '../phase_switcher.dart';
import 'number_text.dart';

enum _Phase { passDeal, dealReveal, asking, hunt, huntResult, passDuel, duelGuess, results }

/// Guess the Number, Everyone Holds format (SDLC 4.2, format B).
/// Every player holds a number. Players question each other in laps; after
/// each lap the group hunts for the richest or the poorest. A correct pick
/// knocks that player out. The last two play a final guessing duel.
class EveryoneHoldsGame extends StatefulWidget {
  const EveryoneHoldsGame({super.key, required this.ctx, required this.themeKey});

  final GameContext ctx;
  final String themeKey;

  @override
  State<EveryoneHoldsGame> createState() => _EveryoneHoldsGameState();
}

class _EveryoneHoldsGameState extends State<EveryoneHoldsGame> {
  GameContext get ctx => widget.ctx;

  late final NumberTheme _theme = ctx.content.theme(widget.themeKey, ctx.regionCode);
  late final Map<String, GeneratedValue> _values;
  late final Map<String, int> _scores = ctx.emptyScores();
  late List<Player> _alive = List.of(ctx.players);
  final List<String> _outOrder = [];

  _Phase _phase = _Phase.passDeal;
  int _dealIndex = 0;
  int _lap = 0;
  List<(Player asker, Player target)> _pairs = [];
  int _pairIndex = 0;
  bool _huntHigh = true;
  Player? _accused;
  bool _accusedCorrect = false;
  int _duelIndex = 0;
  final Map<String, double> _duelGuesses = {};
  String? _duelWinner;

  @override
  void initState() {
    super.initState();
    final spiceRound = ctx.spice.startRound();
    final tiers = [for (final p in ctx.players) spiceRound.pickTier(ctx.rng, playerId: p.id)];
    spiceRound.finish();
    final dealt = NumberGenerator.generateSpread(
      _theme,
      _theme.rangeFor(ctx.regionCode),
      tiers,
      ctx.rng,
      familySafe: ctx.familyMode,
    );
    _values = {for (var i = 0; i < ctx.players.length; i++) ctx.players[i].id: dealt[i]};
  }

  void _go(_Phase phase) => setState(() => _phase = phase);

  /// Each alive player asks one other alive player; nobody asks themselves.
  void _buildLap() {
    final order = List.of(_alive)..shuffle(ctx.rng);
    _pairs = [for (var i = 0; i < order.length; i++) (order[i], order[(i + 1) % order.length])];
    _pairIndex = 0;
  }

  void _afterDealReveal() {
    if (_dealIndex < ctx.players.length - 1) {
      setState(() {
        _dealIndex++;
        _phase = _Phase.passDeal;
      });
    } else {
      _buildLap();
      _go(_Phase.asking);
    }
  }

  void _nextPair() {
    if (_pairIndex < _pairs.length - 1) {
      setState(() => _pairIndex++);
    } else {
      setState(() {
        _huntHigh = ctx.rng.nextBool();
        _phase = _Phase.hunt;
      });
    }
  }

  void _accuse(String playerId) {
    final accused = _alive.firstWhere((p) => p.id == playerId);
    final target = _huntHigh
        ? _alive.reduce((a, b) => _values[a.id]!.value >= _values[b.id]!.value ? a : b)
        : _alive.reduce((a, b) => _values[a.id]!.value <= _values[b.id]!.value ? a : b);
    final correct = _values[accused.id]!.value == _values[target.id]!.value;
    setState(() {
      _accused = accused;
      _accusedCorrect = correct;
      if (correct) {
        _outOrder.add(accused.id);
        // The earlier you are found, the fewer points you keep.
        _scores[accused.id] = (_scores[accused.id] ?? 0) + _outOrder.length;
        _alive = _alive.where((p) => p.id != accused.id).toList();
      } else {
        // Being misread is a reward: you hid your number well.
        _scores[accused.id] = (_scores[accused.id] ?? 0) + 1;
      }
      _phase = _Phase.huntResult;
    });
    revealHaptic();
  }

  void _afterHunt() {
    if (_alive.length <= 2) {
      setState(() {
        _duelIndex = 0;
        _phase = _Phase.passDuel;
      });
    } else {
      setState(() {
        _lap++;
        _buildLap();
        _phase = _Phase.asking;
      });
    }
  }

  void _lockDuelGuess(double value) {
    _duelGuesses[_alive[_duelIndex].id] = value;
    if (_duelIndex == 0 && _alive.length == 2) {
      setState(() {
        _duelIndex = 1;
        _phase = _Phase.passDuel;
      });
      return;
    }
    // Each duellist guessed the other's value; the closer guess wins.
    final a = _alive[0], b = _alive[1];
    final distanceA = guessDistance(_duelGuesses[a.id]!, _values[b.id]!.value);
    final distanceB = guessDistance(_duelGuesses[b.id]!, _values[a.id]!.value);
    final winner = distanceA <= distanceB ? a : b;
    final loser = winner == a ? b : a;
    final n = ctx.players.length;
    _scores[winner.id] = (_scores[winner.id] ?? 0) + n + 1;
    _scores[loser.id] = (_scores[loser.id] ?? 0) + n - 1;
    _duelWinner = winner.id;
    revealHaptic();
    _go(_Phase.results);
  }

  String _valueText(String playerId) => numberText(_values[playerId]!.value, _theme, ctx.region);

  @override
  Widget build(BuildContext context) {
    final (high, low) = _theme.huntWords;
    return GameScaffold(
      title: 'Everyone holds: ${_theme.name}',
      progress: '${_alive.length} left',
      child: PhaseSwitcher(
        phaseKey: '$_phase-$_dealIndex-$_lap-$_pairIndex-$_duelIndex',
        child: _body(context, high, low),
      ),
    );
  }

  Widget _body(BuildContext context, String high, String low) {
    final text = Theme.of(context).textTheme;
    switch (_phase) {
      case _Phase.passDeal:
        return PassPhoneGate(
          name: ctx.players[_dealIndex].name,
          hint: 'Everyone gets their own ${_theme.name.toLowerCase()}. Keep it secret.',
          onReady: () => _go(_Phase.dealReveal),
        );
      case _Phase.dealReveal:
        final player = ctx.players[_dealIndex];
        final value = _values[player.id]!;
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              PhaseHeader(title: _theme.reveal, body: 'Answer questions honestly, but never say the number.'),
              const SizedBox(height: 24),
              HoldToReveal(
                secret: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      child: Text(_valueText(player.id), style: text.displayMedium?.copyWith(color: AppColors.primary)),
                    ),
                    if (value.flavour != null) ...[
                      const SizedBox(height: 12),
                      Text(value.flavour!, textAlign: TextAlign.center, style: text.titleMedium),
                    ],
                  ],
                ),
              ),
              const Spacer(),
              BigButton(label: 'Got it', onPressed: _afterDealReveal),
            ],
          ),
        );
      case _Phase.asking:
        final (asker, target) = _pairs[_pairIndex];
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PhaseHeader(
                title: 'Lap ${_lap + 1}',
                body: 'One question each. Listen closely: after this lap you hunt for someone.',
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PlayerAvatar(name: asker.name, size: 56),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Icon(Icons.arrow_forward_rounded, color: AppColors.muted, size: 32),
                        ),
                        PlayerAvatar(name: target.name, size: 56),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('${asker.name} asks ${target.name}', textAlign: TextAlign.center, style: text.headlineMedium),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text('Question ${_pairIndex + 1} of ${_pairs.length}', textAlign: TextAlign.center, style: text.bodyMedium),
              const Spacer(),
              BigButton(label: _pairIndex < _pairs.length - 1 ? 'Next question' : 'Start the hunt', onPressed: _nextPair),
            ],
          ),
        );
      case _Phase.hunt:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Find the', style: text.titleMedium, textAlign: TextAlign.center),
              Text(
                _huntHigh ? high : low,
                textAlign: TextAlign.center,
                style: text.displayLarge?.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 8),
              Text('Talk it over, agree on one name, then tap it.', textAlign: TextAlign.center, style: text.bodyMedium),
              const SizedBox(height: 24),
              PlayerPicker(names: {for (final p in _alive) p.id: p.name}, onPick: _accuse),
            ],
          ),
        );
      case _Phase.huntResult:
        final accused = _accused!;
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              PlayerAvatar(name: accused.name, size: 88),
              const SizedBox(height: 16),
              Text("${accused.name}'s ${_theme.name.toLowerCase()}", style: text.titleMedium),
              FittedBox(child: CountUpText(value: _values[accused.id]!.value, format: (v) => numberText(v, _theme, ctx.region))),
              const SizedBox(height: 16),
              Text(
                _accusedCorrect ? 'Caught! ${accused.name} is out.' : 'Wrong! ${accused.name} hid it well (+1).',
                textAlign: TextAlign.center,
                style: text.headlineMedium?.copyWith(color: _accusedCorrect ? AppColors.danger : AppColors.success),
              ),
              const Spacer(),
              BigButton(label: _alive.length <= 2 ? 'Final duel' : 'Next lap', onPressed: _afterHunt),
            ],
          ),
        );
      case _Phase.passDuel:
        final me = _alive[_duelIndex];
        final other = _alive[1 - _duelIndex];
        return PassPhoneGate(
          name: me.name,
          hint: "Final duel: guess ${other.name}'s exact ${_theme.name.toLowerCase()}.",
          onReady: () => _go(_Phase.duelGuess),
        );
      case _Phase.duelGuess:
        final other = _alive[1 - _duelIndex];
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              PhaseHeader(title: "Guess ${other.name}'s number", body: 'Closer guess wins the duel.'),
              const SizedBox(height: 16),
              NumberKeypad(region: ctx.region, unitKind: _theme.unitKind, onSubmit: _lockDuelGuess),
            ],
          ),
        );
      case _Phase.results:
        final everyone = List.of(ctx.players)..sort((a, b) => (_scores[b.id] ?? 0).compareTo(_scores[a.id] ?? 0));
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text('${ctx.names[_duelWinner] ?? ''} wins the duel!', textAlign: TextAlign.center, style: text.headlineMedium),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: everyone.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final p = everyone[i];
                    final v = _values[p.id]!;
                    return StaggerIn(
                      index: i,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
                        child: Row(
                          children: [
                            PlayerAvatar(name: p.name, size: 36),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                  Text(
                                    v.tier == Tier.chaos && v.flavour != null ? '${_valueText(p.id)}  ${v.flavour}' : _valueText(p.id),
                                    style: const TextStyle(color: AppColors.muted),
                                  ),
                                ],
                              ),
                            ),
                            Text('+${_scores[p.id] ?? 0}',
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primary)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              BigButton(label: 'See results', onPressed: () => ctx.onComplete(_scores)),
            ],
          ),
        );
    }
  }
}
