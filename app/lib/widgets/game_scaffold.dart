import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import 'big_button.dart';

/// Frame for every game screen: game name, round counter and a quit button
/// that asks first, so a stray tap never throws away a block.
class GameScaffold extends StatelessWidget {
  const GameScaffold({super.key, required this.title, required this.child, this.progress, this.onQuit});

  final String title;
  final String? progress;
  final Widget child;
  final VoidCallback? onQuit;

  Future<void> _confirmQuit(BuildContext context) async {
    final quit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Leave this game?'),
        content: const Text('Scores from this block will not count.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep playing')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Leave')),
        ],
      ),
    );
    if (quit == true) {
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
        if (!didPop) _confirmQuit(context);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Leave game',
            icon: const Icon(Icons.close),
            onPressed: () => _confirmQuit(context),
          ),
          title: Text(title),
          actions: [
            if (progress != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(progress!, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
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
