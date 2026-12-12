import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/night_controller.dart';
import '../games/game_catalog.dart';
import '../games/game_context.dart';
import '../games/game_registry.dart';
import '../widgets/big_button.dart';
import '../widgets/count_up_text.dart';
import 'block_summary_screen.dart';

/// Hosts one block of one game: shows the rules card the first time tonight,
/// then the game, then hands its scores to the night and opens the summary.
class GameHostScreen extends StatefulWidget {
  const GameHostScreen({super.key, required this.gameKey});

  final String gameKey;

  @override
  State<GameHostScreen> createState() => _GameHostScreenState();
}

class _GameHostScreenState extends State<GameHostScreen> {
  final NightController _night = Get.find<NightController>();
  late bool _showRules = !_night.rulesSeen.contains(widget.gameKey);
  late final GameContext _ctx = GameContext(gameKey: widget.gameKey, onComplete: _complete);
  bool _completed = false;

  void _complete(Map<String, int> scores) {
    if (_completed) return;
    _completed = true;
    _night.finishBlock(widget.gameKey, scores);
    Get.off(() => const BlockSummaryScreen(), transition: Transition.fadeIn);
  }

  @override
  Widget build(BuildContext context) {
    if (!_showRules) return buildGame(_ctx);
    final game = GameCatalog.byKey(widget.gameKey);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(leading: IconButton(tooltip: 'Back', icon: const Icon(Icons.close), onPressed: Get.back)),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Up next', style: text.titleMedium?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 4),
              Text(game.name, style: text.displayMedium?.copyWith(color: AppColors.primary)),
              const SizedBox(height: 8),
              Text(game.tagline, style: text.bodyLarge),
              const SizedBox(height: 28),
              for (var i = 0; i < game.rules.length; i++)
                StaggerIn(
                  index: i + 2,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(color: AppColors.surfaceHigh, shape: BoxShape.circle),
                          child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w900)),
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: Text(game.rules[i], style: text.titleMedium)),
                      ],
                    ),
                  ),
                ),
              const Spacer(),
              BigButton(
                label: "Let's play",
                icon: Icons.play_arrow_rounded,
                onPressed: () => setState(() {
                  _night.rulesSeen.add(widget.gameKey);
                  _showRules = false;
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
