import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../logic/number_generator.dart';
import '../../logic/scoring.dart';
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

enum _Phase { passToHolder, holderReveal, asking, passToGuesser, guessing, reveal }

/// Guess the Number, Hot Seat format (SDLC 4.2, format A).
/// One holder gets a secret number; everyone asks one question; everyone guesses
/// privately; points go by how close each guess was.
class HotSeatGame extends StatefulWidget {
  const HotSeatGame({super.key, required this.ctx, required this.themeKeys});

  final GameContext ctx;

  /// Themes to rotate through, one per round.
  final List<String> themeKeys;

  @override
  State<HotSeatGame> createState() => _HotSeatGameState();
}

class _HotSeatGameState extends State<HotSeatGame> {
  GameContext get ctx => widget.ctx;

  late final int _rounds = ctx.players.length.clamp(1, 3);
  late final int _firstHolder = ctx.rng.nextInt(ctx.players.length);
  late final Map<String, int> _blockScores = ctx.emptyScores();

  int _round = 0;
  _Phase _phase = _Phase.passToHolder;
  late NumberTheme _theme;
  late GeneratedValue _secret;
  late Player _holder;
  List<Player> _guessers = [];
  int _askIndex = 0;
  int _guessIndex = 0;
  final Map<String, double> _guesses = {};
  Map<String, int> _roundScores = {};
  String? _prompt;

  @override
  void initState() {
    super.initState();
    _startRound();
  }

  void _startRound() {
    final players = ctx.players;
    _holder = players[(_firstHolder + _round) % players.length];
    _guessers = [
      for (var i = 1; i < players.length; i++) players[(_firstHolder + _round + i) % players.length],
    ];
    _theme = ctx.content.theme(widget.themeKeys[_round % widget.themeKeys.length], ctx.regionCode);
    final spiceRound = ctx.spice.startRound();
    final tier = spiceRound.pickTier(ctx.rng, playerId: _holder.id);
    _secret = NumberGenerator.generate(
      _theme,
      _theme.rangeFor(ctx.regionCode),
      tier,
      ctx.rng,
      familySafe: ctx.familyMode,
    );
    spiceRound.finish();
    _askIndex = 0;
    _guessIndex = 0;
    _guesses.clear();
    _roundScores = {};
    _prompt = null;
    _phase = _Phase.passToHolder;
  }

  void _go(_Phase phase) => setState(() => _phase = phase);

  void _nextAsker() {
    setState(() {
      _prompt = null;
      if (_askIndex < _guessers.length - 1) {
        _askIndex++;
      } else {
        _askIndex = _guessers.length; // everyone has asked
      }
    });
  }

  void _showPrompt() {
    final prompts = ctx.content.promptsFor(_theme.key, ctx.regionCode, ctx.familyMode);
    if (prompts.isEmpty) return;
    setState(() => _prompt = prompts[ctx.rng.nextInt(prompts.length)]);
  }

  void _lockGuess(double value) {
    _guesses[_guessers[_guessIndex].id] = value;
    if (_guessIndex < _guessers.length - 1) {
      setState(() {
        _guessIndex++;
        _phase = _Phase.passToGuesser;
      });
    } else {
      _roundScores = rankScores(_secret.value, _guesses);
      _roundScores.forEach((id, points) => _blockScores[id] = (_blockScores[id] ?? 0) + points);
      revealHaptic();
      _go(_Phase.reveal);
    }
  }

  void _afterReveal() {
    if (_round < _rounds - 1) {
      setState(() {
        _round++;
        _startRound();
      });
    } else {
      ctx.onComplete(_blockScores);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'Guess the ${_theme.name}',
      progress: 'Round ${_round + 1} of $_rounds',
      child: PhaseSwitcher(phaseKey: '$_round-$_phase-$_guessIndex', child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    final text = Theme.of(context).textTheme;
    switch (_phase) {
      case _Phase.passToHolder:
        return PassPhoneGate(
          name: _holder.name,
          hint: "You're in the hot seat. Only you will see the number.",
          onReady: () => _go(_Phase.holderReveal),
        );
      case _Phase.holderReveal:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              PhaseHeader(title: _theme.reveal, body: _theme.intro),
              const SizedBox(height: 24),
              HoldToReveal(
                secret: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      child: Text(
                        numberText(_secret.value, _theme, ctx.region),
                        style: text.displayMedium?.copyWith(color: AppColors.primary),
                      ),
                    ),
                    if (_secret.flavour != null) ...[
                      const SizedBox(height: 12),
                      Text(_secret.flavour!, textAlign: TextAlign.center, style: text.titleMedium),
                    ],
                  ],
                ),
              ),
              const Spacer(),
              BigButton(
                label: 'Got it. Put the phone down',
                onPressed: () => _go(_Phase.asking),
              ),
            ],
          ),
        );
      case _Phase.asking:
        final done = _askIndex >= _guessers.length;
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PhaseHeader(
                title: 'Question time',
                body: 'Everyone asks ${_holder.name} one question. ${_holder.name} answers honestly but never says the number.',
              ),
              const SizedBox(height: 28),
              if (!done) ...[
                _AskCard(asker: _guessers[_askIndex].name, holder: _holder.name),
                const SizedBox(height: 16),
                AnimatedSize(
                  duration: Motion.of(context, Motion.quick),
                  curve: Motion.easeOut,
                  child: _prompt == null
                      ? const SizedBox(width: double.infinity)
                      : Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceHigh,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text('Try: "$_prompt"', style: text.titleMedium),
                        ),
                ),
              ] else
                Text('Everyone has asked.', style: text.titleLarge),
              const Spacer(),
              if (!done) ...[
                BigButton(label: 'Stuck? Suggest a question', style: BigButtonStyle.ghost, onPressed: _showPrompt),
                const SizedBox(height: 12),
                BigButton(
                  label: _askIndex < _guessers.length - 1 ? 'Next question' : 'Last question asked',
                  onPressed: _nextAsker,
                ),
              ] else ...[
                BigButton(
                  label: 'One more lap',
                  style: BigButtonStyle.secondary,
                  onPressed: () => setState(() => _askIndex = 0),
                ),
                const SizedBox(height: 12),
                BigButton(label: 'Time to guess', onPressed: () => _go(_Phase.passToGuesser)),
              ],
            ],
          ),
        );
      case _Phase.passToGuesser:
        return PassPhoneGate(
          name: _guessers[_guessIndex].name,
          hint: 'Type your guess where nobody else can see it.',
          onReady: () => _go(_Phase.guessing),
        );
      case _Phase.guessing:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              PhaseHeader(
                title: "${_guessers[_guessIndex].name}'s guess",
                body: "What is ${_holder.name}'s ${_theme.name.toLowerCase()}?",
              ),
              const SizedBox(height: 16),
              NumberKeypad(region: ctx.region, unitKind: _theme.unitKind, onSubmit: _lockGuess),
            ],
          ),
        );
      case _Phase.reveal:
        final ordered = _guesses.entries.toList()
          ..sort((a, b) => (_roundScores[b.key] ?? 0).compareTo(_roundScores[a.key] ?? 0));
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text("${_holder.name}'s ${_theme.name.toLowerCase()} was", style: text.titleMedium),
              const SizedBox(height: 8),
              FittedBox(
                child: CountUpText(
                  value: _secret.value,
                  format: (v) => numberText(v, _theme, ctx.region),
                ),
              ),
              if (_secret.flavour != null) ...[
                const SizedBox(height: 6),
                Text(_secret.flavour!, textAlign: TextAlign.center, style: text.titleMedium),
              ],
              const SizedBox(height: 20),
              Expanded(
                child: ListView.separated(
                  itemCount: ordered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final entry = ordered[i];
                    return StaggerIn(
                      index: i + 6,
                      child: _GuessRow(
                        name: ctx.names[entry.key] ?? '?',
                        guess: numberText(entry.value, _theme, ctx.region),
                        points: _roundScores[entry.key] ?? 0,
                        best: i == 0,
                      ),
                    );
                  },
                ),
              ),
              BigButton(label: _round < _rounds - 1 ? 'Next round' : 'See results', onPressed: _afterReveal),
            ],
          ),
        );
    }
  }
}

class _AskCard extends StatelessWidget {
  const _AskCard({required this.asker, required this.holder});

  final String asker;
  final String holder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          PlayerAvatar(name: asker, size: 56),
          const SizedBox(width: 16),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: asker, style: const TextStyle(fontWeight: FontWeight.w900)),
                const TextSpan(text: ' asks '),
                TextSpan(text: holder, style: const TextStyle(fontWeight: FontWeight.w900)),
              ]),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _GuessRow extends StatelessWidget {
  const _GuessRow({required this.name, required this.guess, required this.points, required this.best});

  final String name;
  final String guess;
  final int points;
  final bool best;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: best ? AppColors.primary.withValues(alpha: 0.14) : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: best ? AppColors.primary : Colors.transparent, width: 1.5),
      ),
      child: Row(
        children: [
          PlayerAvatar(name: name, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text(guess, style: const TextStyle(color: AppColors.muted)),
              ],
            ),
          ),
          Text('+$points', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.primary)),
        ],
      ),
    );
  }
}
