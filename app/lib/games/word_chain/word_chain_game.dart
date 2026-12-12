import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../app/theme.dart';
import '../../models/player.dart';
import '../../widgets/big_button.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/press_scale.dart';
import '../game_context.dart';
import '../phase_switcher.dart';

enum _Phase { start, turn, out, end }

/// Word Chain (SDLC 4.7), for a group or a duel. Say a word starting with the
/// letter shown, tap the word's last letter, pass the phone. The turn timer
/// shrinks every lap; running out of time costs a heart.
class WordChainGame extends StatefulWidget {
  const WordChainGame({super.key, required this.ctx});

  final GameContext ctx;

  @override
  State<WordChainGame> createState() => _WordChainGameState();
}

class _WordChainGameState extends State<WordChainGame> with SingleTickerProviderStateMixin {
  GameContext get ctx => widget.ctx;

  static const int startHearts = 3;
  /// Turn time by difficulty (easy .. extra hard): where it starts and how low it shrinks.
  static const List<double> _start = [14, 10, 7, 5];
  static const List<double> _min = [6, 4, 3, 2.5];
  double get startSeconds => _start[ctx.settings.difficultyOf(ctx.gameKey) - 1];
  double get minSeconds => _min[ctx.settings.difficultyOf(ctx.gameKey) - 1];
  static const String letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  late final Map<String, int> _hearts = {for (final p in ctx.players) p.id: startHearts};
  late List<Player> _alive = List.of(ctx.players)..shuffle(ctx.rng);
  final List<String> _outOrder = [];
  late final Ticker _ticker = createTicker(_tick);
  final Stopwatch _watch = Stopwatch();

  _Phase _phase = _Phase.start;
  late String _startWord;
  late String _letter;
  String? _category;
  int _turnIndex = 0;
  int _turnsTaken = 0;
  late double _remaining = startSeconds;
  Player? _lastOut;

  double get _turnSeconds {
    final lap = _turnsTaken ~/ _alive.length.clamp(1, 99);
    return (startSeconds - lap * 0.5).clamp(minSeconds, startSeconds).toDouble();
  }

  Player get _current => _alive[_turnIndex % _alive.length];

  @override
  void initState() {
    super.initState();
    _startWord = ctx.picker.startWord(ctx.rng);
    _letter = _startWord.characters.last.toUpperCase();
    if (!letters.contains(_letter)) _letter = 'A';
    if (ctx.rng.nextDouble() < 0.3) {
      _category = const ['Food only', 'Animals only', 'Places only', 'Things at home only'][ctx.rng.nextInt(4)];
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _beginTurn() {
    if (_alive.length <= 1) return;
    _watch
      ..reset()
      ..start();
    _remaining = _turnSeconds;
    if (!_ticker.isActive) _ticker.start();
    setState(() => _phase = _Phase.turn);
  }

  void _tick(Duration _) {
    final left = _turnSeconds - _watch.elapsedMilliseconds / 1000;
    if (left <= 0) {
      _timeout();
    } else {
      setState(() => _remaining = left);
    }
  }

  void _timeout() {
    _watch.stop();
    _ticker.stop();
    _loseHeart(_current);
  }

  void _loseHeart(Player player) {
    revealHaptic();
    _hearts[player.id] = (_hearts[player.id] ?? 1) - 1;
    if (_hearts[player.id]! <= 0) {
      final removed = _alive.indexWhere((p) => p.id == player.id);
      final current = _turnIndex % _alive.length;
      _outOrder.add(player.id);
      _alive = _alive.where((p) => p.id != player.id).toList();
      // Removing someone before the current player shifts the current player back one
      // place; removing the current player lets the next one slide into this spot.
      _turnIndex = removed < current ? current - 1 : current;
      if (_alive.isNotEmpty) _turnIndex %= _alive.length;
      _lastOut = player;
      if (_alive.length <= 1) {
        _watch.stop();
        _ticker.stop();
      }
      setState(() => _phase = _alive.length <= 1 ? _Phase.end : _Phase.out);
    } else {
      // Same letter, same player tries again with a fresh clock.
      _beginTurn();
    }
  }

  void _pickLetter(String letter) {
    _watch.stop();
    setState(() {
      _letter = letter;
      _turnsTaken++;
      _turnIndex = (_turnIndex + 1) % _alive.length;
    });
    _beginTurn();
  }

  void _challenge() async {
    _watch.stop();
    final previous = _alive[(_turnIndex - 1 + _alive.length) % _alive.length];
    final invalid = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text("Challenge ${previous.name}'s word?"),
        content: const Text('Group vote: was it a real word that started with the right letter and was not repeated?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('It was fine')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Invalid')),
        ],
      ),
    );
    if (!mounted) return;
    if (invalid == true) {
      _ticker.stop();
      _loseHeart(previous);
    } else {
      _watch.start();
    }
  }

  Map<String, int> _finalScores() {
    final scores = ctx.emptyScores();
    for (var i = 0; i < _outOrder.length; i++) {
      scores[_outOrder[i]] = i + 1;
    }
    for (final p in _alive) {
      scores[p.id] = ctx.players.length + 1;
    }
    return scores;
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: ctx.players.length == 2 ? 'Word Chain Duel' : 'Word Chain',
      progress: '${_alive.length} left',
      child: PhaseSwitcher(phaseKey: '$_phase-$_turnsTaken-${_outOrder.length}', child: _body(context)),
    );
  }

  Widget _hearts3(Player p) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < startHearts; i++)
            Icon(i < (_hearts[p.id] ?? 0) ? Icons.favorite : Icons.favorite_border,
                color: AppColors.danger, size: 18),
        ],
      );

  Widget _body(BuildContext context) {
    final text = Theme.of(context).textTheme;
    switch (_phase) {
      case _Phase.start:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text('Starting word', style: text.titleMedium?.copyWith(color: AppColors.muted)),
              Text(_startWord, textAlign: TextAlign.center, style: text.displayMedium),
              if (_category != null) ...[
                const SizedBox(height: 12),
                Text(_category!, style: text.headlineMedium?.copyWith(color: AppColors.teal)),
              ],
              const SizedBox(height: 16),
              Text('${_current.name} starts with "$_letter"', style: text.titleLarge),
              const Spacer(),
              BigButton(label: 'Start the clock', onPressed: _beginTurn),
            ],
          ),
        );
      case _Phase.turn:
        final fraction = (_remaining / _turnSeconds).clamp(0.0, 1.0);
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  PlayerAvatar(name: _current.name, size: 44),
                  const SizedBox(width: 12),
                  Expanded(child: Text(_current.name, style: text.headlineMedium)),
                  _hearts3(_current),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 12,
                  backgroundColor: AppColors.surfaceHigh,
                  color: fraction < 0.3 ? AppColors.danger : AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              if (_category != null) Text(_category!, style: text.titleMedium?.copyWith(color: AppColors.teal)),
              Text('Say a word starting with', style: text.titleMedium),
              Text(_letter, style: text.displayLarge?.copyWith(color: AppColors.primaryShade, fontSize: 96)),
              Text('Then tap its LAST letter', style: text.bodyMedium),
              const SizedBox(height: 8),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  children: [
                    for (final l in letters.split(''))
                      PressScale(
                        onTap: () => _pickLetter(l),
                        semanticsLabel: 'Last letter $l',
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
                          child: Text(l, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                        ),
                      ),
                  ],
                ),
              ),
              if (_turnsTaken > 0)
                BigButton(label: 'Challenge the last word', style: BigButtonStyle.ghost, compact: true, onPressed: _challenge),
            ],
          ),
        );
      case _Phase.out:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              PlayerAvatar(name: _lastOut!.name, size: 88),
              const SizedBox(height: 16),
              Text('${_lastOut!.name} is out!', style: text.displayMedium?.copyWith(color: AppColors.danger)),
              const SizedBox(height: 12),
              Text('Next up: ${_current.name} with "$_letter"', style: text.titleLarge),
              const Spacer(),
              BigButton(label: 'Keep going', onPressed: _beginTurn),
            ],
          ),
        );
      case _Phase.end:
        final winner = _alive.isEmpty ? null : _alive.first;
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              if (winner != null) ...[
                PlayerAvatar(name: winner.name, size: 96),
                const SizedBox(height: 16),
                Text('${winner.name} wins the chain!', textAlign: TextAlign.center, style: text.displayMedium?.copyWith(color: AppColors.primaryShade)),
              ],
              const Spacer(),
              BigButton(label: 'See results', onPressed: () => ctx.onComplete(_finalScores())),
            ],
          ),
        );
    }
  }
}
