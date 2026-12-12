import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/settings_controller.dart';
import '../games/game_catalog.dart';
import 'press_scale.dart';

/// Opens the how-to-play cards for [gameKey]: one illustrated card per rule,
/// swipe or tap through, Skip at any time. Marks the tutorial as seen.
Future<void> showHowToPlay(BuildContext context, String gameKey) async {
  Get.find<SettingsController>().markTutorialSeen(gameKey);
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close how to play',
    barrierColor: AppColors.ink.withValues(alpha: 0.55),
    transitionDuration: Motion.of(context, Motion.reveal),
    pageBuilder: (context, _, __) => _HowToPlay(gameKey: gameKey),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Motion.easeOut);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(curved), child: child),
      );
    },
  );
}

class _HowToPlay extends StatefulWidget {
  const _HowToPlay({required this.gameKey});

  final String gameKey;

  @override
  State<_HowToPlay> createState() => _HowToPlayState();
}

class _HowToPlayState extends State<_HowToPlay> {
  final PageController _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int to) => _pages.animateToPage(to, duration: Motion.of(context, Motion.reveal), curve: Motion.easeOut);

  @override
  Widget build(BuildContext context) {
    final game = GameCatalog.byKey(widget.gameKey);
    final style = GameStyle.of(widget.gameKey);
    final scenes = GameStyle.sceneArt(widget.gameKey);
    final last = _index == game.rules.length - 1;
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Material(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(32),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('HOW TO PLAY', style: Theme.of(context).textTheme.titleLarge)),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(foregroundColor: AppColors.primaryShade),
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 380,
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: game.rules.length,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (context, i) => Column(
                        children: [
                          Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: AppColors.ink, width: 2.5),
                            ),
                            child: AspectRatio(
                              aspectRatio: 4 / 3,
                              child: Image.asset(scenes[i.clamp(0, scenes.length - 1)], fit: BoxFit.cover, cacheWidth: 800),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            game.rules[i],
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontFamily: AppTheme.font, fontSize: 19, height: 1.3, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < game.rules.length; i++)
                        AnimatedContainer(
                          duration: Motion.of(context, Motion.quick),
                          curve: Motion.easeOut,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _index ? 26 : 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: i == _index ? style.color : AppColors.outline,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _ChunkyButton(
                        color: AppColors.surfaceHigh,
                        shade: AppColors.pocket,
                        ink: _index == 0 ? AppColors.muted : AppColors.ink,
                        label: 'Back',
                        icon: Icons.arrow_back_rounded,
                        onTap: _index == 0 ? null : () => _go(_index - 1),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ChunkyButton(
                          color: style.color,
                          shade: style.shade,
                          ink: style.ink,
                          label: last ? 'GOT IT' : 'NEXT',
                          onTap: last ? () => Navigator.pop(context) : () => _go(_index + 1),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChunkyButton extends StatelessWidget {
  const _ChunkyButton({required this.color, required this.shade, required this.ink, required this.label, this.icon, this.onTap});

  final Color color;
  final Color shade;
  final Color ink;
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      semanticsLabel: label,
      child: Container(
        decoration: BoxDecoration(color: shade, borderRadius: BorderRadius.circular(18)),
        padding: const EdgeInsets.only(bottom: 4),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
          child: icon != null
              ? Icon(icon, color: ink)
              : Text(label, style: TextStyle(fontFamily: AppTheme.font, fontSize: 19, fontWeight: FontWeight.w800, color: ink)),
        ),
      ),
    );
  }
}
