import 'package:flutter/material.dart';
import '../services/sound_service.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/night_controller.dart';
import '../games/game_catalog.dart';
import '../widgets/big_button.dart';
import '../widgets/count_up_text.dart';
import '../widgets/player_avatar.dart';
import '../widgets/press_scale.dart';
import 'game_host_screen.dart';
import 'home_screen.dart';
import 'library_screen.dart';

/// After every block: who scored, the night leaderboard, and the choice to
/// play the same game again, let the autopilot pick, or end the night.
class BlockSummaryScreen extends StatefulWidget {
  const BlockSummaryScreen({super.key});

  @override
  State<BlockSummaryScreen> createState() => _BlockSummaryScreenState();
}

class _BlockSummaryScreenState extends State<BlockSummaryScreen> {
  @override
  void initState() {
    super.initState();
    playSfx(Sfx.win);
  }

  final NightController _night = Get.find<NightController>();
  bool? _liked;

  void _rate(bool liked) {
    if (_liked != null || _night.lastBlock == null) return;
    _night.rate(_night.lastBlock!.gameKey, liked);
    setState(() => _liked = liked);
    tapHaptic();
  }

  Future<void> _endNight() async {
    await _night.endNight();
    Get.offAll(() => const HomeScreen());
  }

  @override
  Widget build(BuildContext context) {
    final block = _night.lastBlock;
    final text = Theme.of(context).textTheme;
    final standings = _night.standings;
    final gameName = block == null ? '' : GameCatalog.byKey(block.gameKey).name;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('$gameName done', style: text.titleMedium?.copyWith(color: AppColors.muted)),
              const SizedBox(height: 4),
              Text('Night leaderboard', style: text.displayMedium),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: standings.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final entry = standings[i];
                    final gained = block?.placement[entry.key.id] ?? 0;
                    return StaggerIn(
                      index: i,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: i == 0 ? AppColors.primary.withValues(alpha: 0.14) : AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: i == 0 ? AppColors.primary : Colors.transparent, width: 1.5),
                        ),
                        child: Row(
                          children: [
                            SizedBox(width: 28, child: Text('${i + 1}', style: text.titleLarge)),
                            PlayerAvatar(name: entry.key.name, size: 40),
                            const SizedBox(width: 12),
                            Expanded(child: Text(entry.key.name, style: text.titleLarge)),
                            if (gained > 0)
                              Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: Text('+$gained', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w800)),
                              ),
                            Text('${entry.value}', style: text.headlineMedium?.copyWith(color: AppColors.primaryShade)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_liked == null ? 'Fun game?' : 'Thanks!', style: text.bodyMedium),
                  IconButton(
                    tooltip: 'Liked it',
                    onPressed: () => _rate(true),
                    icon: Icon(Icons.thumb_up_alt_outlined, color: _liked == true ? AppColors.success : AppColors.muted),
                  ),
                  IconButton(
                    tooltip: 'Not for us',
                    onPressed: () => _rate(false),
                    icon: Icon(Icons.thumb_down_alt_outlined, color: _liked == false ? AppColors.danger : AppColors.muted),
                  ),
                ],
              ),
              BigButton(
                label: 'Next game',
                icon: Icons.casino_outlined,
                onPressed: () => Get.off(() => GameHostScreen(gameKey: _night.nextGame()), transition: Transition.fadeIn),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: BigButton(
                      label: 'Same again',
                      style: BigButtonStyle.secondary,
                      onPressed: block == null
                          ? null
                          : () => Get.off(() => GameHostScreen(gameKey: block.gameKey), transition: Transition.fadeIn),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BigButton(
                      label: 'Choose game',
                      style: BigButtonStyle.secondary,
                      onPressed: () => Get.off(() => const LibraryScreen(), transition: Transition.fadeIn),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: BigButton(label: 'End night', style: BigButtonStyle.ghost, onPressed: _endNight)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
