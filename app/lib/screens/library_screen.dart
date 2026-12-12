import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/night_controller.dart';
import '../games/game_catalog.dart';
import '../widgets/count_up_text.dart';
import '../widgets/press_scale.dart';
import 'game_host_screen.dart';
import 'players_screen.dart';

/// Every game, for groups who want to pick one themselves.
/// During a night it shows only games that fit tonight's group.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final night = Get.find<NightController>();
    final active = night.active.value;
    final games = active ? GameCatalog.forPlayers(night.players.length) : GameCatalog.all;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(active ? 'Games for ${night.players.length} players' : 'All games')),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: games.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final game = games[i];
          return StaggerIn(
            index: i,
            child: PressScale(
              semanticsLabel: game.name,
              onTap: () => active
                  ? Get.off(() => GameHostScreen(gameKey: game.key))
                  : Get.to(() => PlayersScreen(startGameKey: game.key)),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.outline, width: 1.5),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(GameStyle.tileArt(game.key), width: 64, height: 64, fit: BoxFit.cover, cacheWidth: 200),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(game.name, style: text.titleLarge),
                          const SizedBox(height: 2),
                          Text(game.tagline, style: text.bodyMedium),
                          const SizedBox(height: 4),
                          Text(
                            game.isDuo ? '2 players' : '${game.minPlayers} to ${game.maxPlayers} players',
                            style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
