import 'package:flutter/material.dart';
import '../../services/sound_service.dart';

import '../../app/theme.dart';
import '../../models/player.dart';
import '../../widgets/big_button.dart';
import '../../widgets/game_scaffold.dart';
import '../../widgets/pass_phone.dart';
import '../../widgets/player_avatar.dart';
import '../../widgets/press_scale.dart';
import '../game_context.dart';
import '../phase_switcher.dart';

enum _Phase { passHider, hide, passPicker, pick, turnResult, end }

/// Don't Eat the Poison (duo) and Poison Pass (group), SDLC 4.8.
/// One player hides four poison cards in a 6 by 4 board; the next player picks
/// cards one at a time and can stop whenever they like. Poison costs a life.
class PoisonGame extends StatefulWidget {
  const PoisonGame({super.key, required this.ctx});

  final GameContext ctx;

  @override
  State<PoisonGame> createState() => _PoisonGameState();
}

class _PoisonGameState extends State<PoisonGame> {
  GameContext get ctx => widget.ctx;

  static const int rows = 6;
  static const int columns = 4;
  static const int cards = rows * columns;
  static const int bombs = 4;
  static const int startLives = 3;

  late final List<Player> _order = List.of(ctx.players)..shuffle(ctx.rng);
  late final Map<String, int> _lives = {for (final p in ctx.players) p.id: startLives};
  late final Map<String, int> _safe = {for (final p in ctx.players) p.id: 0};
  late final int _maxTurns = ctx.players.length * 2;

  _Phase _phase = _Phase.passHider;
  int _turn = 0;
  final Set<int> _bombs = {};
  final Set<int> _opened = {};
  bool _hitPoison = false;
  int _turnSafe = 0;

  List<Player> get _alive => _order.where((p) => (_lives[p.id] ?? 0) > 0).toList();

  /// Fixed at the start of each turn, so a player losing their last life
  /// does not shift who the screen is talking about mid-turn.
  late Player _picker;
  late Player _hider;

  @override
  void initState() {
    super.initState();
    _seatTurn();
  }

  /// Pickers take turns among living players; the hider is the living player before them.
  void _seatTurn() {
    final alive = _alive;
    final index = _turn % alive.length;
    _picker = alive[index];
    _hider = alive[(index - 1 + alive.length) % alive.length];
  }

  void _go(_Phase phase) => setState(() => _phase = phase);

  void _toggleBomb(int index) {
    setState(() {
      if (_bombs.contains(index)) {
        _bombs.remove(index);
      } else if (_bombs.length < bombs) {
        _bombs.add(index);
      }
    });
    tapHaptic();
  }

  void _open(int index) {
    if (_opened.contains(index) || _hitPoison) return;
    playSfx(Sfx.card);
    setState(() {
      _opened.add(index);
      if (_bombs.contains(index)) {
        _hitPoison = true;
        _lives[_picker.id] = (_lives[_picker.id] ?? 1) - 1;
      } else {
        _turnSafe++;
        _safe[_picker.id] = (_safe[_picker.id] ?? 0) + 1;
      }
    });
    if (_hitPoison) {
      revealHaptic();
      playSfx(Sfx.fail);
      Future.delayed(const Duration(milliseconds: 700), () {
        if (mounted) _go(_Phase.turnResult);
      });
    } else if (_opened.length == cards - bombs) {
      // Every safe card found: the turn ends on its own.
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) _go(_Phase.turnResult);
      });
    }
  }

  void _nextTurn() {
    final pickerSurvived = (_lives[_picker.id] ?? 0) > 0;
    setState(() {
      // If the picker just died, the living list shrank and the same index
      // already points at the next player, so the turn counter stays put.
      if (pickerSurvived) _turn++;
      _bombs.clear();
      _opened.clear();
      _hitPoison = false;
      _turnSafe = 0;
      final done = _alive.length <= 1 || _turn >= _maxTurns;
      if (!done) _seatTurn();
      _phase = done ? _Phase.end : _Phase.passHider;
    });
  }

  Map<String, int> _finalScores() => {
        for (final p in ctx.players) p.id: (_safe[p.id] ?? 0) + ((_lives[p.id] ?? 0) > 0 ? 3 : 0),
      };

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: ctx.players.length == 2 ? "Don't Eat the Poison" : 'Poison Pass',
      progress: 'Turn ${(_turn + 1).clamp(1, _maxTurns)} of $_maxTurns',
      child: PhaseSwitcher(phaseKey: '$_phase-$_turn', child: _body(context)),
    );
  }

  /// The board fills the space it is given: six rows of four, square cards.
  Widget _board({required bool hiding}) {
    const gap = 8.0;
    return LayoutBuilder(
      builder: (context, box) {
        final side = ((box.maxWidth - gap * (columns - 1)) / columns)
            .clamp(0.0, (box.maxHeight - gap * (rows - 1)) / rows)
            .toDouble();
        return Center(
          child: SizedBox(
            width: side * columns + gap * (columns - 1),
            height: side * rows + gap * (rows - 1),
            child: GridView.count(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              crossAxisCount: columns,
              mainAxisSpacing: gap,
              crossAxisSpacing: gap,
              children: [
                for (var i = 0; i < cards; i++)
                  _Card(
                    size: side,
                    state: hiding
                        ? (_bombs.contains(i) ? _CardState.bomb : _CardState.hidden)
                        : !_opened.contains(i)
                            ? _CardState.hidden
                            : _bombs.contains(i)
                                ? _CardState.bomb
                                : _CardState.safe,
                    onTap: hiding ? () => _toggleBomb(i) : () => _open(i),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context) {
    final text = Theme.of(context).textTheme;
    switch (_phase) {
      case _Phase.passHider:
        return PassPhoneGate(
          name: _hider.name,
          hint: '${_picker.name} must look away while you hide the poison.',
          onReady: () => _go(_Phase.hide),
        );
      case _Phase.hide:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              PhaseHeader(
                title: 'Hide $bombs poison cards',
                body: 'Tap four cards (${_bombs.length} of $bombs). ${_picker.name} will pick from this board.',
              ),
              const SizedBox(height: 16),
              Expanded(child: _board(hiding: true)),
              const SizedBox(height: 16),
              BigButton(label: 'Done hiding', onPressed: _bombs.length == bombs ? () => _go(_Phase.passPicker) : null),
            ],
          ),
        );
      case _Phase.passPicker:
        return PassPhoneGate(name: _picker.name, hint: '$bombs of the $cards cards are poison. Stop whenever you like.', onReady: () => _go(_Phase.pick));
      case _Phase.pick:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                children: [
                  PlayerAvatar(name: _picker.name, size: 44),
                  const SizedBox(width: 12),
                  Expanded(child: Text(_picker.name, style: text.headlineMedium)),
                  for (var i = 0; i < startLives; i++)
                    Icon(i < (_lives[_picker.id] ?? 0) ? Icons.favorite : Icons.favorite_border, color: AppColors.danger),
                ],
              ),
              const SizedBox(height: 8),
              Text('Safe cards this turn: $_turnSafe', style: text.titleMedium),
              const SizedBox(height: 16),
              Expanded(child: _board(hiding: false)),
              const SizedBox(height: 16),
              BigButton(
                label: 'Stop and keep $_turnSafe',
                style: BigButtonStyle.secondary,
                onPressed: _hitPoison ? null : () => _go(_Phase.turnResult),
              ),
            ],
          ),
        );
      case _Phase.turnResult:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text(
                _hitPoison ? '${_picker.name} ate the poison!' : '${_picker.name} played it safe',
                textAlign: TextAlign.center,
                style: text.displayMedium?.copyWith(color: _hitPoison ? AppColors.danger : AppColors.success),
              ),
              const SizedBox(height: 12),
              Text(
                (_lives[_picker.id] ?? 0) <= 0 ? '${_picker.name} is out of lives.' : '+$_turnSafe safe cards',
                style: text.titleLarge,
              ),
              const Spacer(),
              BigButton(label: 'Next turn', onPressed: _nextTurn),
            ],
          ),
        );
      case _Phase.end:
        final ranked = List.of(ctx.players)
          ..sort((a, b) => (_finalScores()[b.id] ?? 0).compareTo(_finalScores()[a.id] ?? 0));
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text('Survivors get +3', style: text.headlineMedium),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: [
                    for (final p in ranked)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
                          child: Row(
                            children: [
                              PlayerAvatar(name: p.name, size: 36),
                              const SizedBox(width: 12),
                              Expanded(child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                              Text('${_lives[p.id]} lives  ·  ${_safe[p.id]} safe', style: const TextStyle(color: AppColors.muted)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              BigButton(label: 'See results', onPressed: () => ctx.onComplete(_finalScores())),
            ],
          ),
        );
    }
  }
}

enum _CardState { hidden, safe, bomb }

class _Card extends StatelessWidget {
  const _Card({required this.state, required this.onTap, required this.size});

  final _CardState state;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (state) {
      _CardState.hidden => (AppColors.surfaceHigh, Icons.help_outline_rounded),
      _CardState.safe => (AppColors.success, Icons.check_rounded),
      _CardState.bomb => (AppColors.danger, Icons.coronavirus_outlined),
    };
    return PressScale(
      onTap: onTap,
      semanticsLabel: state.name,
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.reveal),
        curve: Motion.easeOut,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size * 0.22)),
        child: Icon(icon, size: size * 0.45, color: state == _CardState.hidden ? AppColors.muted : AppColors.background),
      ),
    );
  }
}
