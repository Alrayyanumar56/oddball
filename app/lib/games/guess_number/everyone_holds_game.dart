import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../logic/everyone_holds_rules.dart';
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
/// Every player holds a number. In each lap every player asks one question, and
/// everyone else answers that same question in turn, so answers can be compared
/// side by side. After each lap the group hunts for the richest or the poorest. A correct pick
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
  List<Player> _askers = [];
  int _askerIndex = 0;
  String? _idea;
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

  /// Every alive player gets one turn to ask, in a fresh random order each lap.
  void _buildLap() {
    _askers = List.of(_alive)..shuffle(ctx.rng);
    _askerIndex = 0;
    _idea = null;
  }

  /// The players who answer the current question, starting with the one after the asker.
  List<Player> get _answerers {
    final asker = _askers[_askerIndex];
    final start = _alive.indexWhere((p) => p.id == asker.id);
    return [for (var i = 1; i < _alive.length; i++) _alive[(start + i) % _alive.length]];
  }

  /// A question idea for this theme, only when asked for.
  void _suggest() {
    var ideas = ctx.content.promptsFor(widget.themeKey, ctx.regionCode, ctx.familyMode);
    if (ideas.isEmpty) ideas = ctx.content.promptsFor('number', ctx.regionCode, ctx.familyMode);
    ideas.remove(_idea);
    if (ideas.isEmpty) return;
    setState(() => _idea = ideas[ctx.rng.nextInt(ideas.length)]);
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

  void _nextAsker() {
    if (_askerIndex < _askers.length - 1) {
      setState(() {
        _askerIndex++;
        _idea = null;
      });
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
    final n = ctx.players.length;
    final outcome = EveryoneHoldsRules.duel(distanceA, distanceB, n);
    _scores[a.id] = (_scores[a.id] ?? 0) + outcome.a;
    _scores[b.id] = (_scores[b.id] ?? 0) + outcome.b;
    // Equally close guesses are a draw: same points, no winner named.
    _duelWinner = outcome.a == outcome.b ? null : (outcome.a > outcome.b ? a.id : b.id);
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
        phaseKey: '$_phase-$_dealIndex-$_lap-$_askerIndex-$_duelIndex',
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
                      child: Text(_valueText(player.id), style: text.displayMedium?.copyWith(color: AppColors.accentText)),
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
        final asker = _askers[_askerIndex];
        final answerers = _answerers;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PhaseHeader(
                title: 'Lap ${_lap + 1}',
                body: 'Everyone asks one question. Everyone else answers it, one by one. Then you hunt.',
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Column(
                  children: [
                    PlayerAvatar(name: asker.name, size: 64),
                    const SizedBox(height: 12),
                    Text('${asker.name} asks everyone', textAlign: TextAlign.center, style: text.headlineMedium),
                    const SizedBox(height: 16),
                    Text('Answering in this order', style: text.bodyMedium),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < answerers.length; i++)
                          Container(
                            padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                            decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(999)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PlayerAvatar(name: answerers[i].name, size: 28),
                                const SizedBox(width: 8),
                                Text('${i + 1}. ${answerers[i].name}', style: const TextStyle(fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_idea != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('Try: "$_idea"', textAlign: TextAlign.center, style: text.titleMedium),
                ),
              BigButton(label: 'Stuck? Suggest a question', style: BigButtonStyle.ghost, compact: true, onPressed: _suggest),
              const SizedBox(height: 12),
              Text('Asker ${_askerIndex + 1} of ${_askers.length}', textAlign: TextAlign.center, style: text.bodyMedium),
              const SizedBox(height: 24),
              BigButton(
                label: _askerIndex < _askers.length - 1 ? 'Everyone answered' : 'Start the hunt',
                onPressed: _nextAsker,
              ),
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
                style: text.displayLarge?.copyWith(color: AppColors.accentText),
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
              Text(_duelWinner == null ? 'A draw! Equally close.' : '${ctx.names[_duelWinner]} wins the duel!', textAlign: TextAlign.center, style: text.headlineMedium),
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
                                    style: TextStyle(color: AppColors.muted),
                                  ),
                                ],
                              ),
                            ),
                            Text('+${_scores[p.id] ?? 0}',
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.accentText)),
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
