import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/night_controller.dart';
import '../screens/game_host_screen.dart';
import 'big_button.dart';

/// Frame for every game screen: game name, round counter and a menu that can skip
/// to the next game, restart this one, or leave. Back gestures open the same menu,
/// so a stray swipe never throws away a game.
class GameScaffold extends StatelessWidget {
  const GameScaffold({super.key, required this.title, required this.child, this.progress, this.onQuit});

  final String title;
  final String? progress;
  final Widget child;
  final VoidCallback? onQuit;

  Future<void> _openMenu(BuildContext context) async {
    final night = Get.find<NightController>();
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (night.active.value) ...[
                BigButton(label: 'Skip to the next game', icon: Icons.skip_next_rounded, onPressed: () => Navigator.pop(context, 'skip')),
                const SizedBox(height: 10),
              ],
              if (night.currentGame != null) ...[
                BigButton(
                  label: 'Restart this game',
                  icon: Icons.restart_alt_rounded,
                  style: BigButtonStyle.secondary,
                  onPressed: () => Navigator.pop(context, 'restart'),
                ),
                const SizedBox(height: 10),
              ],
              BigButton(label: 'Leave', icon: Icons.logout_rounded, style: BigButtonStyle.ghost, onPressed: () => Navigator.pop(context, 'leave')),
              const SizedBox(height: 8),
              Text('Skipping or restarting drops this game\'s scores.',
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13)),
            ],
          ),
        ),
      ),
    );
    switch (choice) {
      case 'skip':
        night.lastGame = night.currentGame;
        Get.off(() => GameHostScreen(gameKey: night.nextGame()), preventDuplicates: false);
      case 'restart':
        Get.off(() => GameHostScreen(gameKey: night.currentGame!), preventDuplicates: false);
      case 'leave':
        if (onQuit != null) {
          onQuit!();
        } else {
          Get.back();
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _openMenu(context);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Game menu',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => _openMenu(context),
          ),
          title: Text(title),
          actions: [
            if (progress != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(progress!, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w800)),
                ),
              ),
          ],
        ),
        body: SafeArea(top: false, child: child),
      ),
    );
  }
}

/// A short headline and body used at the top of game phases.
class PhaseHeader extends StatelessWidget {
  const PhaseHeader({super.key, required this.title, this.body});

  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
        if (body != null) ...[
          const SizedBox(height: 6),
          Text(body!, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ],
    );
  }
}

/// Player list for choosing a name (votes, "who guessed it?").
class PlayerPicker extends StatelessWidget {
  const PlayerPicker({super.key, required this.names, required this.onPick, this.extraLabel, this.onExtra});

  final Map<String, String> names;
  final ValueChanged<String> onPick;
  final String? extraLabel;
  final VoidCallback? onExtra;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final entry in names.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BigButton(label: entry.value, style: BigButtonStyle.secondary, onPressed: () => onPick(entry.key)),
          ),
        if (extraLabel != null && onExtra != null)
          BigButton(label: extraLabel!, style: BigButtonStyle.ghost, onPressed: onExtra),
      ],
    );
  }
}
