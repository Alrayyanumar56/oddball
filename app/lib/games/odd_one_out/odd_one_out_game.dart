import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../logic/number_generator.dart';
import '../../logic/region_format.dart';
import '../../logic/undercover.dart';
import '../../models/content.dart';
import '../../models/player.dart';
import '../../widgets/big_button.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/option_chips.dart';
import '../../widgets/pass_phone.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/press_scale.dart';
import '../../widgets/sticker_text.dart';
import '../game_context.dart';
import '../phase_switcher.dart';

enum _Phase { setup, passDeal, dealReveal, clues, vote, whiteGuess, voteResult, end }

enum _RoundKind { surprise, words, numbers }

/// Odd One Out: the Undercover-style game, with Mr. White.
///
/// Most players share a secret. The undercover player has a close but different
/// one and is not told. Mr. White (5+ players) has nothing, is told so, and must
/// bluff; if voted out he gets one guess at the group's secret to win outright.
/// The secret is a word, or in a number round a value such as a monthly salary.
/// The rules live in logic/undercover.dart; this file is only the screens.
class OddOneOutGame extends StatefulWidget {
  const OddOneOutGame({super.key, required this.ctx});

  final GameContext ctx;

  @override
  State<OddOneOutGame> createState() => _OddOneOutGameState();
}

class _OddOneOutGameState extends State<OddOneOutGame> {
  GameContext get ctx => widget.ctx;

  _Phase _phase = _Phase.setup;
  _RoundKind _kind = _RoundKind.surprise;

  // Dealt at start
  late Map<String, Role> _roles;
  String _civilianSecret = '';
  String _undercoverSecret = '';
  String? _frame; // number rounds: "Your monthly salary"
  String? _category; // number rounds: what Mr. White is told, e.g. "Monthly salary"
  bool _isNumberRound = false;

  // During play
  late List<Player> _alive = List.of(ctx.players);
  List<Player> _order = const [];
  int _dealIndex = 0;
  int _clueIndex = 0;
  int _clueRound = 0;
  Player? _votedOut;
  Winner? _winner;
  String? _hint;

  int? get _undercoverChoice => ctx.settings.undercovers.value < 0 ? null : ctx.settings.undercovers.value;
  int? get _whiteChoice => ctx.settings.mrWhites.value < 0 ? null : ctx.settings.mrWhites.value;
  bool get _hasMrWhite =>
      Undercover.roleCounts(ctx.players.length, undercovers: _undercoverChoice, whites: _whiteChoice).mrWhite > 0;

  Role _role(Player p) => _roles[p.id]!;

  // Setup ------------------------------------------------------------------------

  void _start() {
    final numbers = switch (_kind) {
      _RoundKind.words => false,
      _RoundKind.numbers => true,
      // Number rounds turn up once the night has warmed up.
      _RoundKind.surprise => ctx.spice.level >= 0.4 && ctx.rng.nextDouble() < 0.35,
    };
    final dealt = numbers ? _dealNumbers() : _dealWords();
    if (!dealt) {
      ctx.onComplete(ctx.emptyScores());
      return;
    }
    _roles = Undercover.assignRoles([for (final p in ctx.players) p.id], ctx.rng,
        undercovers: _undercoverChoice, whites: _whiteChoice);
    setState(() {
      _isNumberRound = numbers;
      _dealIndex = 0;
      _phase = _Phase.passDeal;
    });
  }

  bool _dealWords() {
    final WordPair? pair = ctx.picker.drawPair(ctx.rng, region: ctx.regionCode, familyMode: ctx.familyMode, locales: ctx.locales);
    if (pair == null) return false;
    final flip = ctx.rng.nextBool();
    _civilianSecret = flip ? pair.b : pair.a;
    _undercoverSecret = flip ? pair.a : pair.b;
    return true;
  }

  bool _dealNumbers() {
    const keys = ['money', 'salary', 'age', 'weight'];
    final theme = ctx.content.theme(keys[ctx.rng.nextInt(keys.length)], ctx.regionCode);
    final range = theme.rangeFor(ctx.regionCode);
    final pair = Undercover.numberPair(
      theme,
      range,
      ctx.spice.level,
      ctx.rng,
      (v) => NumberGenerator.humanRound(v, theme.unitKind),
    );
    _civilianSecret = formatValue(pair.civilian, theme.unitKind, ctx.region);
    _undercoverSecret = formatValue(pair.undercover, theme.unitKind, ctx.region);
    _frame = theme.reveal;
    _category = theme.name;
    return true;
  }

  // Dealing ----------------------------------------------------------------------

  void _afterDeal() {
    if (_dealIndex < ctx.players.length - 1) {
      setState(() {
        _dealIndex++;
        _phase = _Phase.passDeal;
      });
    } else {
      _startClueRound();
    }
  }

  // Clues and votes --------------------------------------------------------------

  void _startClueRound() {
    final ids = Undercover.clueOrder(
      [for (final p in _alive) p.id],
      _roles,
      ctx.settings.whiteFirst.value,
      ctx.rng,
    );
    setState(() {
      _order = [for (final id in ids) _alive.firstWhere((p) => p.id == id)];
      _clueIndex = 0;
      _hint = null;
      _phase = _Phase.clues;
    });
  }

  void _nextClue() {
    if (_clueIndex < _order.length - 1) {
      setState(() {
        _clueIndex++;
        _hint = null;
      });
    } else {
      setState(() => _phase = _Phase.vote);
    }
  }

  void _showHint() {
    final scope = _isNumberRound ? 'odd-one-out-number' : 'odd-one-out';
    final prompts = ctx.content.promptsFor(scope, ctx.regionCode, ctx.familyMode)..remove(_hint);
    if (prompts.isEmpty) return;
    setState(() => _hint = prompts[ctx.rng.nextInt(prompts.length)]);
  }

  void _vote(String playerId) {
    final player = _alive.firstWhere((p) => p.id == playerId);
    revealHaptic();
    setState(() {
      _votedOut = player;
      _alive = _alive.where((p) => p.id != playerId).toList();
      _phase = _role(player) == Role.mrWhite ? _Phase.whiteGuess : _Phase.voteResult;
    });
  }

  void _whiteGuessed(bool right) {
    if (right) {
      _finish(Winner.mrWhite);
    } else {
      setState(() => _phase = _Phase.voteResult);
    }
  }

  void _afterVoteResult() {
    final winner = Undercover.outcome(_alive.map((p) => p.id), _roles);
    if (winner != null) {
      _finish(winner);
    } else {
      setState(() => _clueRound++);
      _startClueRound();
    }
  }

  void _finish(Winner winner) {
    setState(() {
      _winner = winner;
      _phase = _Phase.end;
    });
  }

  // Screens ----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'Odd One Out',
      progress: _phase == _Phase.setup ? null : '${_alive.length} players left',
      child: PhaseSwitcher(phaseKey: '$_phase-$_dealIndex-$_clueIndex-$_clueRound', child: _body(context)),
    );
  }

  Widget _body(BuildContext context) => switch (_phase) {
        _Phase.setup => _setup(context),
        _Phase.passDeal => PassPhoneGate(
            name: ctx.players[_dealIndex].name,
            hint: 'Your secret is next. Keep the screen to yourself.',
            onReady: () => setState(() => _phase = _Phase.dealReveal),
          ),
        _Phase.dealReveal => _dealReveal(context, ctx.players[_dealIndex]),
        _Phase.clues => _clues(context),
        _Phase.vote => _voteScreen(),
        _Phase.whiteGuess => _whiteGuess(context),
        _Phase.voteResult => _voteResult(context),
        _Phase.end => _end(context),
      };

  Widget _setup(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Everyone gets the same secret. Almost.', style: text.headlineMedium),
          const SizedBox(height: 8),
          Text(
            _hasMrWhite
                ? 'One player has a slightly different one and does not know it. One player, Mr. White, gets nothing at all.'
                : 'One player has a slightly different one and does not know it.',
            style: text.bodyLarge?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 28),
          OptionChips<_RoundKind>(
            label: 'Secret',
            options: const {_RoundKind.surprise: 'Surprise me', _RoundKind.words: 'Words', _RoundKind.numbers: 'Numbers'},
            value: _kind,
            onChanged: (k) => setState(() => _kind = k),
          ),
          if (_hasMrWhite) ...[
            const SizedBox(height: 24),
            OptionChips<WhiteFirst>(
              label: 'Mr. White can give the first clue',
              options: const {WhiteFirst.off: 'Off', WhiteFirst.on: 'On', WhiteFirst.random: 'Random'},
              value: ctx.settings.whiteFirst.value,
              onChanged: (v) => setState(() => ctx.settings.setWhiteFirst(v)),
            ),
          ],
          const SizedBox(height: 36),
          BigButton(label: 'Deal secrets', icon: Icons.style_rounded, onPressed: _start),
        ],
      ),
    );
  }

  Widget _dealReveal(BuildContext context, Player player) {
    final text = Theme.of(context).textTheme;
    final role = _role(player);
    final Widget secret;
    if (role == Role.mrWhite) {
      secret = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const StickerText('Mr. White', color: AppColors.ink, size: 52, tilt: -0.01),
          const SizedBox(height: 14),
          Text(
            _isNumberRound
                ? 'You have no number. Everyone else has: ${_category!.toLowerCase()}.'
                : 'You have no word.',
            textAlign: TextAlign.center,
            style: text.titleMedium,
          ),
          const SizedBox(height: 10),
          Text(
            'Tip: let two people go before you, then say something that fits both.',
            textAlign: TextAlign.center,
            style: text.bodyMedium,
          ),
        ],
      );
    } else {
      final value = role == Role.undercover ? _undercoverSecret : _civilianSecret;
      secret = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_frame != null) ...[
            Text(_frame!, style: text.titleMedium?.copyWith(color: AppColors.muted)),
            const SizedBox(height: 12),
          ],
          StickerText(value, size: _isNumberRound ? 60 : 52, tilt: -0.01),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          PhaseHeader(
            title: 'Your secret',
            body: role == Role.mrWhite ? null : 'You might be the odd one out. Nobody will tell you.',
          ),
          const SizedBox(height: 24),
          HoldToReveal(secret: secret),
          const Spacer(),
          BigButton(label: 'Got it, pass on', onPressed: _afterDeal),
        ],
      ),
    );
  }

  Widget _clues(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final player = _order[_clueIndex];
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PhaseHeader(
            title: 'Clue round ${_clueRound + 1}',
            body: _isNumberRound
                ? 'Say one thing your number lets you do, or how it feels. Never the number.'
                : 'Say one word that fits your secret. Too obvious helps the odd one out; too vague looks suspicious.',
          ),
          const Spacer(),
          PlayerAvatar(name: player.name, size: 96),
          const SizedBox(height: 16),
          Text('${player.name}, your clue', textAlign: TextAlign.center, style: text.displayMedium),
          const SizedBox(height: 20),
          AnimatedSize(
            duration: Motion.of(context, Motion.quick),
            curve: Motion.easeOut,
            child: _hint == null
                ? const SizedBox(width: double.infinity)
                : Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(16)),
                    child: Text('Idea: $_hint', style: text.titleMedium),
                  ),
          ),
          const Spacer(),
          BigButton(label: 'Stuck? Give me an idea', style: BigButtonStyle.ghost, onPressed: _showHint),
          const SizedBox(height: 8),
          BigButton(label: _clueIndex < _order.length - 1 ? 'Next player' : 'Time to vote', onPressed: _nextClue),
        ],
      ),
    );
  }

  Widget _voteScreen() => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PhaseHeader(title: 'Vote someone out', body: 'Argue it out, agree on one name, then tap it.'),
            const SizedBox(height: 20),
            PlayerPicker(names: {for (final p in _alive) p.id: p.name}, onPick: _vote),
          ],
        ),
      );

  Widget _whiteGuess(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = _votedOut!.name;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          PlayerAvatar(name: name, size: 88),
          const SizedBox(height: 16),
          Text('$name was Mr. White.', textAlign: TextAlign.center, style: text.headlineMedium),
          const SizedBox(height: 12),
          Text(
            'One guess, out loud: what is everyone\'s ${_isNumberRound ? 'number' : 'word'}? Get it right and Mr. White wins.',
            textAlign: TextAlign.center,
            style: text.bodyLarge,
          ),
          const Spacer(),
          BigButton(label: 'Said "$_civilianSecret"', onPressed: () => _whiteGuessed(true)),
          const SizedBox(height: 12),
          BigButton(label: 'Wrong guess', style: BigButtonStyle.secondary, onPressed: () => _whiteGuessed(false)),
        ],
      ),
    );
  }

  Widget _voteResult(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final role = _role(_votedOut!);
    final (line, color) = switch (role) {
      Role.civilian => ('${_votedOut!.name} was innocent.', AppColors.danger),
      Role.undercover => ('${_votedOut!.name} was the odd one out!', AppColors.success),
      Role.mrWhite => ('Mr. White is out. Wrong guess.', AppColors.success),
    };
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          PlayerAvatar(name: _votedOut!.name, size: 88),
          const SizedBox(height: 16),
          Text(line, textAlign: TextAlign.center, style: text.headlineMedium?.copyWith(color: color)),
          const Spacer(),
          BigButton(label: 'Continue', onPressed: _afterVoteResult),
        ],
      ),
    );
  }

  Widget _end(BuildContext context) {
    final text = Theme.of(context).textTheme;
    String namesWith(Role r) => ctx.players.where((p) => _role(p) == r).map((p) => p.name).join(' and ');
    final headline = switch (_winner!) {
      Winner.civilians => 'The group wins!',
      Winner.impostors => 'The impostors win!',
      Winner.mrWhite => 'Mr. White guessed it!',
    };
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          StickerText(headline, size: 44, tilt: -0.015),
          const SizedBox(height: 28),
          _roleLine(context, 'Group', _civilianSecret, AppColors.text),
          _roleLine(context, 'Odd one out (${namesWith(Role.undercover)})', _undercoverSecret, AppColors.blue),
          if (_roles.values.contains(Role.mrWhite)) _roleLine(context, 'Mr. White', namesWith(Role.mrWhite), AppColors.lilac),
          const Spacer(),
          Text(_isNumberRound ? 'Number round' : 'Word round', style: text.bodyMedium),
          const SizedBox(height: 12),
          BigButton(label: 'See results', onPressed: () => ctx.onComplete(Undercover.scores(_roles, _winner!))),
        ],
      ),
    );
  }

  Widget _roleLine(BuildContext context, String label, String value, Color color) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: text.titleMedium?.copyWith(color: AppColors.muted))),
          Flexible(child: Text(value, textAlign: TextAlign.end, style: text.titleLarge?.copyWith(color: color))),
        ],
      ),
    );
  }
}
