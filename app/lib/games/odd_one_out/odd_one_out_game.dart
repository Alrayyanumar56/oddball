import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../models/content.dart';
import '../../models/player.dart';
import '../../widgets/big_button.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/pass_phone.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/press_scale.dart';
import '../game_context.dart';
import '../phase_switcher.dart';

enum _Phase { passDeal, dealReveal, clues, vote, voteResult, lastChance, end }

/// Odd One Out (SDLC 4.4), the Undercover-style game. Most players share a
/// word; the odd player (two with 7+ players) has a similar but different one.
class OddOneOutGame extends StatefulWidget {
  const OddOneOutGame({super.key, required this.ctx});

  final GameContext ctx;

  @override
  State<OddOneOutGame> createState() => _OddOneOutGameState();
}

class _OddOneOutGameState extends State<OddOneOutGame> {
  GameContext get ctx => widget.ctx;

  late final WordPair? _pair = ctx.picker.drawPair(
    ctx.rng,
    region: ctx.regionCode,
    familyMode: ctx.familyMode,
    locales: ctx.locales,
  );
  late final bool _flip = ctx.rng.nextBool();
  late final Set<String> _oddIds;
  late List<Player> _alive = List.of(ctx.players);
  late final List<Player> _dealOrder = List.of(ctx.players)..shuffle(ctx.rng);

  _Phase _phase = _Phase.passDeal;
  int _dealIndex = 0;
  int _clueIndex = 0;
  int _clueRound = 0;
  Player? _votedOut;
  bool? _oddWins;
  bool _guessedWord = false;

  String get _civilianWord => _flip ? _pair!.b : _pair!.a;
  String get _oddWord => _flip ? _pair!.a : _pair!.b;

  @override
  void initState() {
    super.initState();
    final count = ctx.players.length >= 7 ? 2 : 1;
    final shuffled = List.of(ctx.players)..shuffle(ctx.rng);
    _oddIds = shuffled.take(count).map((p) => p.id).toSet();
  }

  void _go(_Phase phase) => setState(() => _phase = phase);

  bool _isOdd(Player p) => _oddIds.contains(p.id);

  void _afterDeal() {
    if (_dealIndex < _dealOrder.length - 1) {
      setState(() {
        _dealIndex++;
        _phase = _Phase.passDeal;
      });
    } else {
      setState(() {
        _clueIndex = 0;
        _phase = _Phase.clues;
      });
    }
  }

  void _nextClue() {
    if (_clueIndex < _alive.length - 1) {
      setState(() => _clueIndex++);
    } else {
      _go(_Phase.vote);
    }
  }

  void _vote(String playerId) {
    final player = _alive.firstWhere((p) => p.id == playerId);
    revealHaptic();
    setState(() {
      _votedOut = player;
      _alive = _alive.where((p) => p.id != playerId).toList();
      _phase = _isOdd(player) ? _Phase.lastChance : _Phase.voteResult;
    });
  }

  void _lastChance(bool guessed) {
    setState(() {
      _guessedWord = guessed;
      _phase = _Phase.voteResult;
    });
  }

  void _afterVoteResult() {
    final oddLeft = _alive.where(_isOdd).length;
    if (_guessedWord) {
      _finish(oddWins: true);
    } else if (oddLeft == 0) {
      _finish(oddWins: false);
    } else if (_alive.length <= 2) {
      _finish(oddWins: true);
    } else {
      setState(() {
        _clueRound++;
        _clueIndex = 0;
        _phase = _Phase.clues;
      });
    }
  }

  void _finish({required bool oddWins}) {
    setState(() {
      _oddWins = oddWins;
      _phase = _Phase.end;
    });
  }

  Map<String, int> _finalScores() {
    final scores = ctx.emptyScores();
    for (final p in ctx.players) {
      if (_oddWins == true && _isOdd(p)) scores[p.id] = 4 + (_guessedWord ? 1 : 0);
      if (_oddWins == false && !_isOdd(p)) scores[p.id] = 2;
    }
    return scores;
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'Odd One Out',
      progress: '${_alive.length} players left',
      child: PhaseSwitcher(phaseKey: '$_phase-$_dealIndex-$_clueIndex-$_clueRound', child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (_pair == null) {
      return Center(child: BigButton(label: 'No word pairs available: skip', expand: false, onPressed: () => ctx.onComplete(ctx.emptyScores())));
    }
    switch (_phase) {
      case _Phase.passDeal:
        return PassPhoneGate(
          name: _dealOrder[_dealIndex].name,
          hint: 'You will see one word. Do not show anyone.',
          onReady: () => _go(_Phase.dealReveal),
        );
      case _Phase.dealReveal:
        final player = _dealOrder[_dealIndex];
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const PhaseHeader(title: 'Your word', body: 'You might be the odd one out. You will not be told.'),
              const SizedBox(height: 24),
              HoldToReveal(
                secret: Text(
                  _isOdd(player) ? _oddWord : _civilianWord,
                  textAlign: TextAlign.center,
                  style: text.displayMedium?.copyWith(color: AppColors.primary),
                ),
              ),
              const Spacer(),
              BigButton(label: 'Got it', onPressed: _afterDeal),
            ],
          ),
        );
      case _Phase.clues:
        final player = _alive[_clueIndex];
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PhaseHeader(
                title: 'Clue round ${_clueRound + 1}',
                body: 'Each player says ONE word that fits their word. Too obvious helps the odd one; too vague looks suspicious.',
              ),
              const Spacer(),
              PlayerAvatar(name: player.name, size: 96),
              const SizedBox(height: 16),
              Text('${player.name}, your clue', textAlign: TextAlign.center, style: text.displayMedium),
              const Spacer(),
              BigButton(label: _clueIndex < _alive.length - 1 ? 'Next player' : 'Time to vote', onPressed: _nextClue),
            ],
          ),
        );
      case _Phase.vote:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PhaseHeader(title: 'Vote someone out', body: 'Discuss, agree on one name, then tap it.'),
              const SizedBox(height: 20),
              PlayerPicker(names: {for (final p in _alive) p.id: p.name}, onPick: _vote),
            ],
          ),
        );
      case _Phase.lastChance:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text('${_votedOut!.name} was the odd one out!', textAlign: TextAlign.center, style: text.headlineMedium),
              const SizedBox(height: 16),
              Text(
                'Last chance: ${_votedOut!.name}, say what you think everyone else\'s word is.',
                textAlign: TextAlign.center,
                style: text.bodyLarge,
              ),
              const Spacer(),
              BigButton(label: 'They guessed "$_civilianWord"', onPressed: () => _lastChance(true)),
              const SizedBox(height: 12),
              BigButton(label: 'Wrong guess', style: BigButtonStyle.secondary, onPressed: () => _lastChance(false)),
            ],
          ),
        );
      case _Phase.voteResult:
        final wasOdd = _isOdd(_votedOut!);
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              PlayerAvatar(name: _votedOut!.name, size: 88),
              const SizedBox(height: 16),
              Text(
                wasOdd
                    ? (_guessedWord ? '${_votedOut!.name} guessed the word and steals the win!' : 'Caught the odd one!')
                    : '${_votedOut!.name} was innocent.',
                textAlign: TextAlign.center,
                style: text.headlineMedium?.copyWith(color: wasOdd ? AppColors.success : AppColors.danger),
              ),
              const Spacer(),
              BigButton(label: 'Continue', onPressed: _afterVoteResult),
            ],
          ),
        );
      case _Phase.end:
        final oddNames = ctx.players.where(_isOdd).map((p) => p.name).join(' and ');
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text(_oddWins == true ? 'The odd one wins!' : 'The group wins!',
                  textAlign: TextAlign.center, style: text.displayMedium?.copyWith(color: AppColors.primary)),
              const SizedBox(height: 20),
              Text('Odd one out: $oddNames', textAlign: TextAlign.center, style: text.titleLarge),
              const SizedBox(height: 8),
              Text('Group word: $_civilianWord   ·   Odd word: $_oddWord', textAlign: TextAlign.center, style: text.bodyLarge),
              const Spacer(),
              BigButton(label: 'See results', onPressed: () => ctx.onComplete(_finalScores())),
            ],
          ),
        );
    }
  }
}
