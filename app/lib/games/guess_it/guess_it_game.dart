import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../models/content.dart';
import '../../models/player.dart';
import '../../widgets/big_button.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/pass_phone.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/sticker_text.dart';
import '../../widgets/press_scale.dart';
import '../game_context.dart';
import '../phase_switcher.dart';

enum _Phase { category, passToHolder, holderReveal, playing, result }

/// Guess It (SDLC 4.3): one holder knows a secret from a deck; the others take
/// turns asking yes-or-no questions or making one guess. Twenty questions.
class GuessItGame extends StatefulWidget {
  const GuessItGame({super.key, required this.ctx});

  final GameContext ctx;

  @override
  State<GuessItGame> createState() => _GuessItGameState();
}

class _GuessItGameState extends State<GuessItGame> {
  GameContext get ctx => widget.ctx;

  static const int questionBudget = 20;
  static const int hintAfter = 10;
  static const int freeRerolls = 2;

  late final int _rounds = ctx.players.length.clamp(1, 3);
  late final int _firstHolder = ctx.rng.nextInt(ctx.players.length);
  late final Map<String, int> _scores = ctx.emptyScores();

  int _round = 0;
  _Phase _phase = _Phase.category;
  String? _deckKey;
  Deck? _deck;
  DeckItem? _item;
  late Player _holder;
  List<Player> _guessers = [];
  int _turn = 0;
  int _questionsUsed = 0;
  int _rerollsLeft = freeRerolls;
  bool _hintShown = false;
  final Set<String> _skipNext = {};
  String? _winnerId;
  String? _message;
  String? _idea;

  @override
  void initState() {
    super.initState();
    _startRound();
  }

  void _startRound() {
    final players = ctx.players;
    _holder = players[(_firstHolder + _round) % players.length];
    _guessers = [for (var i = 1; i < players.length; i++) players[(_firstHolder + _round + i) % players.length]];
    _deckKey = ctx.picker.pickDeck(
      ctx.rng,
      avoid: _deckKey,
      region: ctx.regionCode,
      familyMode: ctx.familyMode,
      locales: ctx.locales,
    );
    _deck = _deckKey == null ? null : ctx.content.deck(_deckKey!);
    final spiceRound = ctx.spice.startRound();
    final tier = spiceRound.pickTier(ctx.rng, playerId: _holder.id);
    spiceRound.finish();
    _item = _deckKey == null ? null : _draw(tier);
    _turn = 0;
    _questionsUsed = 0;
    _rerollsLeft = freeRerolls;
    _hintShown = false;
    _skipNext.clear();
    _winnerId = null;
    _message = null;
    _phase = _Phase.category;
  }

  DeckItem? _draw(Tier tier) => ctx.picker.drawDeckItem(
        _deckKey!,
        tier,
        ctx.rng,
        region: ctx.regionCode,
        familyMode: ctx.familyMode,
        locales: ctx.locales,
      );

  void _go(_Phase phase) => setState(() => _phase = phase);

  void _reroll() {
    if (_rerollsLeft == 0 || _item == null) return;
    ctx.picker.reroll(_deckKey!, _item!, gameKey: ctx.gameKey);
    setState(() {
      _rerollsLeft--;
      _item = _draw(Tier.normal) ?? _item;
    });
    ctx.picker.served(ctx.gameKey, _item!.id);
  }

  Player get _currentGuesser => _guessers[_turn % _guessers.length];

  /// Moves to the next guesser, skipping anyone who guessed wrong last time.
  void _advanceTurn() {
    for (var i = 0; i < _guessers.length; i++) {
      _turn++;
      final next = _currentGuesser;
      if (_skipNext.remove(next.id)) continue;
      return;
    }
  }

  /// One question idea at a time, only when asked for. Ideas come from this deck's own
  /// question list (a job gets job questions, a brand gets brand questions), never from
  /// the secret item, so they cannot give it away. Custom packs use the general list.
  void _suggest() {
    var ideas = ctx.content.promptsFor('guess-it:$_deckKey', ctx.regionCode, ctx.familyMode);
    if (ideas.isEmpty) ideas = ctx.content.promptsFor('guess-it', ctx.regionCode, ctx.familyMode);
    ideas.remove(_idea);
    if (ideas.isEmpty) return;
    setState(() => _idea = ideas[ctx.rng.nextInt(ideas.length)]);
  }

  void _answer() {
    setState(() {
      _questionsUsed++;
      _message = null;
      _idea = null;
      if (_questionsUsed >= questionBudget) {
        _phase = _Phase.result;
      } else {
        _advanceTurn();
      }
    });
  }

  void _wrongGuess() {
    setState(() {
      _skipNext.add(_currentGuesser.id);
      _message = '${_currentGuesser.name} skips their next turn.';
      _advanceTurn();
    });
  }

  void _correct() {
    final winner = _currentGuesser;
    _scores[winner.id] = (_scores[winner.id] ?? 0) + 3 + (_questionsUsed < 8 ? 1 : 0);
    _scores[_holder.id] = (_scores[_holder.id] ?? 0) + 1;
    ctx.picker.guessed(ctx.gameKey, _item!.id);
    revealHaptic();
    setState(() {
      _winnerId = winner.id;
      _phase = _Phase.result;
    });
  }

  void _afterResult() {
    if (_round < _rounds - 1) {
      setState(() {
        _round++;
        _startRound();
      });
    } else {
      ctx.onComplete(_scores);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: _deck?.label ?? 'Guess It',
      progress: 'Round ${_round + 1} of $_rounds',
      child: PhaseSwitcher(phaseKey: '$_round-$_phase', child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (_item == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            Text('No cards left for this group\'s settings.', textAlign: TextAlign.center, style: text.titleLarge),
            const Spacer(),
            BigButton(label: 'Skip this game', onPressed: () => ctx.onComplete(_scores)),
          ],
        ),
      );
    }
    switch (_phase) {
      case _Phase.category:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text('This round', style: text.titleMedium?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 8),
              Text(_deck!.label, textAlign: TextAlign.center, style: text.displayMedium?.copyWith(color: AppColors.primary)),
              const SizedBox(height: 16),
              Text('${_holder.name} holds the secret. Everyone else asks.', textAlign: TextAlign.center, style: text.bodyLarge),
              const Spacer(),
              BigButton(label: 'Give the phone to ${_holder.name}', onPressed: () => _go(_Phase.passToHolder)),
            ],
          ),
        );
      case _Phase.passToHolder:
        return PassPhoneGate(name: _holder.name, onReady: () => _go(_Phase.holderReveal));
      case _Phase.holderReveal:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const PhaseHeader(title: 'Your secret', body: "Don't know it? Swap it. Nobody will know."),
              const SizedBox(height: 24),
              HoldToReveal(
                secret: StickerText(_item!.text, size: 52, tilt: -0.01),
                onFirstReveal: () => ctx.picker.served(ctx.gameKey, _item!.id),
              ),
              const SizedBox(height: 16),
              BigButton(
                label: _rerollsLeft > 0 ? 'Swap it ($_rerollsLeft left)' : 'No swaps left',
                style: BigButtonStyle.ghost,
                icon: Icons.shuffle,
                onPressed: _rerollsLeft > 0 ? _reroll : null,
              ),
              const Spacer(),
              BigButton(label: 'Start questions', onPressed: () => _go(_Phase.playing)),
            ],
          ),
        );
      case _Phase.playing:
        final left = questionBudget - _questionsUsed;
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _QuestionMeter(used: _questionsUsed, total: questionBudget),
              const SizedBox(height: 8),
              Text('$left questions left', textAlign: TextAlign.center, style: text.titleMedium),
              const SizedBox(height: 20),
              Row(
                children: [
                  PlayerAvatar(name: _currentGuesser.name, size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text("${_currentGuesser.name}'s turn: ask or guess", style: text.headlineMedium),
                  ),
                ],
              ),
              SizedBox(
                height: 28,
                child: _message == null ? null : Center(child: Text(_message!, style: const TextStyle(color: AppColors.muted))),
              ),
              if (_questionsUsed >= hintAfter)
                _hintShown
                    ? Text('Hint: it starts with "${_item!.text.characters.first.toUpperCase()}"',
                        textAlign: TextAlign.center, style: text.titleLarge?.copyWith(color: AppColors.teal))
                    : BigButton(
                        label: 'Give a hint (first letter)',
                        style: BigButtonStyle.ghost,
                        compact: true,
                        onPressed: () => setState(() => _hintShown = true),
                      ),
              AnimatedSize(
                duration: Motion.of(context, Motion.quick),
                curve: Motion.easeOut,
                child: _idea == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('Try: "$_idea"', textAlign: TextAlign.center, style: text.titleMedium),
                      ),
              ),
              const Spacer(),
              BigButton(label: 'Stuck? Suggest a question', style: BigButtonStyle.ghost, compact: true, onPressed: _suggest),
              const SizedBox(height: 8),
              Text('${_holder.name} answers:', style: text.bodyMedium),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: BigButton(label: 'Yes', style: BigButtonStyle.secondary, onPressed: _answer)),
                  const SizedBox(width: 10),
                  Expanded(child: BigButton(label: 'No', style: BigButtonStyle.secondary, onPressed: _answer)),
                  const SizedBox(width: 10),
                  Expanded(child: BigButton(label: 'Kinda', style: BigButtonStyle.secondary, onPressed: _answer)),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: BigButton(label: 'Wrong guess', style: BigButtonStyle.ghost, onPressed: _wrongGuess)),
                  const SizedBox(width: 10),
                  Expanded(child: BigButton(label: 'Correct!', icon: Icons.check, onPressed: _correct)),
                ],
              ),
            ],
          ),
        );
      case _Phase.result:
        final winner = _winnerId == null ? null : ctx.names[_winnerId];
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text('It was', style: text.titleMedium),
              const SizedBox(height: 8),
              Text(_item!.text, textAlign: TextAlign.center, style: text.displayMedium?.copyWith(color: AppColors.primary)),
              const SizedBox(height: 20),
              Text(
                winner == null
                    ? 'Nobody got it in $questionBudget questions.'
                    : '$winner got it in $_questionsUsed questions!',
                textAlign: TextAlign.center,
                style: text.headlineMedium,
              ),
              const Spacer(),
              BigButton(label: _round < _rounds - 1 ? 'Next round' : 'See results', onPressed: _afterResult),
            ],
          ),
        );
    }
  }
}

/// Twenty segments that fill up as questions are used, like a burning fuse.
class _QuestionMeter extends StatelessWidget {
  const _QuestionMeter({required this.used, required this.total});

  final int used;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: AnimatedContainer(
              duration: Motion.of(context, Motion.quick),
              curve: Motion.easeOut,
              height: 10,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                color: i < used ? (total - used <= 5 ? AppColors.danger : AppColors.primary) : AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
      ],
    );
  }
}
