import 'package:flutter/material.dart';
import '../../services/sound_service.dart';

import '../../app/theme.dart';
import '../../logic/hot_seat_rules.dart';
import '../../logic/number_generator.dart';
import '../../models/number_theme.dart';
import '../../models/player.dart';
import '../../widgets/big_button.dart';
import '../../widgets/count_up_text.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/number_keypad.dart';
import '../../widgets/pass_phone.dart';
import '../../widgets/sticker_text.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/press_scale.dart';
import '../game_context.dart';
import '../phase_switcher.dart';
import 'number_text.dart';

enum _Phase { passToHolder, holderReveal, asking, guessing, reveal }

/// Guess the Number, Hot Seat format, played like the short-form videos:
/// one holder gets a secret number; everyone asks one question; then everyone
/// guesses out loud in turn and the app answers higher or lower. Laps repeat
/// until someone hits it or [HotSeatRules.maxLaps] run out. The rules are in
/// logic/hot_seat_rules.dart.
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

  late final int _rounds = ctx.rounds;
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
  final Map<String, double> _guesses = {}; // each player's closest guess
  Map<String, int> _roundScores = {};
  String? _prompt;
  int _lap = 1;
  double? _lastGuess;
  Verdict? _lastVerdict;
  String? _hitterId;
  int? _hitLap;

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
    _lap = 1;
    _lastGuess = null;
    _lastVerdict = null;
    _hitterId = null;
    _hitLap = null;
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
    // Theme questions plus the ones that work for any number ("How many digits?").
    final prompts = [
      ...ctx.content.promptsFor(_theme.key, ctx.regionCode, ctx.familyMode),
      ...ctx.content.promptsFor('number', ctx.regionCode, ctx.familyMode),
    ]..remove(_prompt);
    if (prompts.isEmpty) return;
    setState(() => _prompt = prompts[ctx.rng.nextInt(prompts.length)]);
  }

  void _startGuessing() => setState(() {
        _guessIndex = 0;
        _lastGuess = null;
        _lastVerdict = null;
        _phase = _Phase.guessing;
      });

  void _lockGuess(double value) {
    final guesser = _guessers[_guessIndex];
    final verdict = HotSeatRules.judge(value, _secret.value);
    HotSeatRules.keepBest(_guesses, guesser.id, value, _secret.value);
    if (verdict == Verdict.hit) {
      _hitterId = guesser.id;
      _hitLap = _lap;
      revealHaptic();
      playSfx(Sfx.success);
    } else {
      tapHaptic();
    }
    setState(() {
      _lastGuess = value;
      _lastVerdict = verdict;
    });
  }

  /// After a verdict is shown: next guesser, another lap, or the reveal.
  void _afterVerdict() {
    if (_hitterId == null && _guessIndex < _guessers.length - 1) {
      setState(() {
        _guessIndex++;
        _lastGuess = null;
        _lastVerdict = null;
      });
    } else if (_hitterId == null && _lap < HotSeatRules.maxLaps) {
      setState(() {
        _lap++;
        _askIndex = 0;
        _prompt = null;
        _phase = _Phase.asking;
      });
    } else {
      _roundScores = HotSeatRules.roundScores(
        actual: _secret.value,
        holderId: _holder.id,
        bestGuesses: _guesses,
        hitterId: _hitterId,
        hitLap: _hitLap,
      );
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
      progress: 'Round ${_round + 1} of $_rounds · lap $_lap',
      child: PhaseSwitcher(phaseKey: '$_round-$_lap-$_phase-$_guessIndex-${_lastVerdict != null}', child: _body(context)),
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
                        style: text.displayMedium?.copyWith(color: AppColors.primaryShade),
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
                title: _lap == 1 ? 'Question time' : 'Lap $_lap: more questions',
                body: 'Everyone asks ${_holder.name} one question. ${_holder.name} answers honestly but never says the number. '
                    '${_holder.name} only scores if someone gets close, so lying backfires.',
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
                BigButton(label: 'Time to guess', onPressed: _startGuessing),
              ],
            ],
          ),
        );
      case _Phase.guessing:
        final guesser = _guessers[_guessIndex];
        if (_lastVerdict != null) return _verdictView(context, guesser);
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              PhaseHeader(
                title: "${guesser.name}, guess out loud",
                body: "Type it in and the phone says higher or lower. What is ${_holder.name}'s ${_theme.name.toLowerCase()}?",
              ),
              const SizedBox(height: 16),
              NumberKeypad(
                key: ValueKey('$_lap-$_guessIndex'),
                region: ctx.region,
                unitKind: _theme.unitKind,
                onSubmit: _lockGuess,
              ),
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
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  _hitterId != null
                      ? '${ctx.names[_hitterId]} hit it in lap $_hitLap. ${_holder.name} gets +${_roundScores[_holder.id] ?? 0} for being findable.'
                      : '${_holder.name} gets +${_roundScores[_holder.id] ?? 0} as the holder.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium,
                ),
              ),
              BigButton(label: _round < _rounds - 1 ? 'Next round' : 'See results', onPressed: _afterReveal),
            ],
          ),
        );
    }
  }

  Widget _verdictView(BuildContext context, Player guesser) {
    final text = Theme.of(context).textTheme;
    final (word, color) = switch (_lastVerdict!) {
      Verdict.higher => ('Higher', AppColors.blue),
      Verdict.lower => ('Lower', AppColors.pink),
      Verdict.hit => ('Got it!', AppColors.success),
    };
    final lastInLap = _guessIndex >= _guessers.length - 1;
    final next = _hitterId != null
        ? 'Reveal'
        : !lastInLap
            ? '${_guessers[_guessIndex + 1].name} guesses next'
            : _lap < HotSeatRules.maxLaps
                ? 'Nobody yet. Another lap of questions'
                : 'Reveal the number';
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          Text('${guesser.name} said ${numberText(_lastGuess!, _theme, ctx.region)}', textAlign: TextAlign.center, style: text.titleLarge),
          const SizedBox(height: 24),
          StickerText(word, color: color, size: 84, tilt: _lastVerdict == Verdict.hit ? -0.02 : 0),
          const Spacer(),
          BigButton(label: next, onPressed: _afterVerdict),
        ],
      ),
    );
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
                TextSpan(text: asker, style: const TextStyle(fontWeight: FontWeight.w800)),
                const TextSpan(text: ' asks '),
                TextSpan(text: holder, style: const TextStyle(fontWeight: FontWeight.w800)),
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
          Text('+$points', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primaryShade)),
        ],
      ),
    );
  }
}
