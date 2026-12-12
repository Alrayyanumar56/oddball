import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/night_controller.dart';
import '../games/game_catalog.dart';
import '../models/game_info.dart';
import '../widgets/count_up_text.dart';
import '../widgets/press_scale.dart';
import 'game_host_screen.dart';
import 'players_screen.dart';

/// Every game, for groups who want to pick one themselves.
/// During a night it shows only games that fit tonight's group.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  static const Map<Energy, IconData> _icons = {
    Energy.talk: Icons.forum_outlined,
    Energy.bluff: Icons.theater_comedy_outlined,
    Energy.reflex: Icons.bolt_outlined,
    Energy.audio: Icons.graphic_eq_rounded,
  };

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
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(16)),
                      child: Icon(_icons[game.energy], color: AppColors.primary),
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
                            style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.w700, fontSize: 13),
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
