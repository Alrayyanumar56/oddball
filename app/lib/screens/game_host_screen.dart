import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/night_controller.dart';
import '../controllers/settings_controller.dart';
import '../games/game_catalog.dart';
import '../games/game_context.dart';
import '../games/game_registry.dart';
import '../services/sound_service.dart';
import '../widgets/game_options.dart';
import '../widgets/how_to_play.dart';
import '../widgets/ink_frame.dart';
import '../widgets/option_chips.dart';
import '../widgets/press_scale.dart';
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
  /// Games whose length is a number of rounds the group can choose.
  static const Set<String> _roundBased = {
    GameCatalog.guessIt,
    GameCatalog.guessNumber,
    GameCatalog.reverseAudio,
    GameCatalog.stopTimer,
  };

  final NightController _night = Get.find<NightController>();
  late bool _showRules = !_night.rulesSeen.contains(widget.gameKey);
  late final GameContext _ctx = GameContext(gameKey: widget.gameKey, onComplete: _complete);
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _night.currentGame = widget.gameKey;
    AppColors.accent = GameStyle.of(widget.gameKey);
    if (Get.isRegistered<SoundService>()) {
      Get.find<SoundService>().gameOpened(silent: widget.gameKey == GameCatalog.reverseAudio);
    }
    // First time this game is played on this phone: open the how-to-play cards once.
    if (_showRules && !Get.find<SettingsController>().tutorialsSeen.contains(widget.gameKey)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showHowToPlay(context, widget.gameKey);
      });
    }
  }

  @override
  void dispose() {
    if (AppColors.accent == GameStyle.of(widget.gameKey)) AppColors.accent = null;
    if (Get.isRegistered<SoundService>()) Get.find<SoundService>().gameClosed();
    super.dispose();
  }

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
    final style = GameStyle.of(widget.gameKey);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            // The outline runs round the curved bottom; its top and sides sit just off-screen.
            child: SizedBox(
              height: 270,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: -3,
                    right: -3,
                    top: -3,
                    bottom: 0,
                    child: InkFrame(
                      radius: 36,
                      topRadius: 0,
                      child: ColoredBox(
                        color: GameStyle.artBackground(widget.gameKey),
                        child: SafeArea(
                          bottom: false,
                          // Soft left and right edges hide any tiny difference between art and band.
                          child: ShaderMask(
                            blendMode: BlendMode.dstIn,
                            shaderCallback: (r) => const LinearGradient(
                              colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
                              stops: [0, 0.12, 0.88, 1],
                            ).createShader(r),
                            child: Image.asset(GameStyle.tileArt(widget.gameKey), fit: BoxFit.contain),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HeroButton(icon: Icons.close_rounded, label: 'Back', onTap: Get.back),
                          const Spacer(),
                          _HeroButton(
                            icon: Icons.question_mark_rounded,
                            label: 'How to play',
                            onTap: () => showHowToPlay(context, widget.gameKey),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('UP NEXT', style: text.labelLarge?.copyWith(color: AppColors.muted, fontWeight: FontWeight.w800, letterSpacing: 1)),
                    const SizedBox(height: 2),
                    Text(game.name, style: text.displayMedium?.copyWith(fontSize: 36)),
                    const SizedBox(height: 6),
                    Text(game.tagline, style: text.bodyLarge?.copyWith(color: AppColors.muted)),
                    const SizedBox(height: 12),
                    _HowToPlayLink(onTap: () => showHowToPlay(context, widget.gameKey), color: style.shade),
                    const SizedBox(height: 16),
                    if (hasGameOptions(widget.gameKey)) ...[
                      GameOptionsCard(gameKey: widget.gameKey, playerCount: _night.players.length),
                      const SizedBox(height: 16),
                    ],
                    if (_roundBased.contains(widget.gameKey))
                      Obx(() {
                        final settings = Get.find<SettingsController>();
                        return OptionChips<int>(
                          label: 'Rounds',
                          options: {for (final n in SettingsController.roundChoices) n: n == 0 ? 'Everyone once' : '$n'},
                          value: settings.roundsPerGame.value,
                          onChanged: settings.setRoundsPerGame,
                        );
                      }),
                    const Spacer(),
                    const SizedBox(height: 20),
                    PressScale(
                      semanticsLabel: "Let's play",
                      onTap: () => setState(() {
                        _night.rulesSeen.add(widget.gameKey);
                        _showRules = false;
                      }),
                      child: Container(
                        decoration: BoxDecoration(color: style.shade, borderRadius: BorderRadius.circular(22)),
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Container(
                          height: 62,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: style.color, borderRadius: BorderRadius.circular(22)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.play_arrow_rounded, color: style.ink, size: 30),
                              const SizedBox(width: 6),
                              Text("LET'S PLAY",
                                  style: TextStyle(fontFamily: AppTheme.font, fontSize: 22, fontWeight: FontWeight.w800, color: style.ink)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: PressScale(
        onTap: onTap,
        semanticsLabel: label,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.ink, width: 2.5),
          ),
          child: Icon(icon, color: AppColors.ink, size: 26),
        ),
      ),
    );
  }
}

class _HowToPlayLink extends StatelessWidget {
  const _HowToPlayLink({required this.onTap, required this.color});

  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      semanticsLabel: 'How to play',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(999), border: Border.all(color: AppColors.outline, width: 1.5)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_rounded, size: 18, color: color),
            const SizedBox(width: 8),
            Text('How to play', style: TextStyle(fontFamily: AppTheme.font, fontSize: 15, fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      ),
    );
  }
}
