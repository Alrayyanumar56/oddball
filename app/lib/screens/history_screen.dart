import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/night_controller.dart';
import '../games/game_catalog.dart';
import '../models/night.dart';
import '../widgets/count_up_text.dart';
import '../widgets/player_avatar.dart';

/// Past game nights: who won, what was played, final standings.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  static String _date(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Future<void> _confirmDelete(BuildContext context, NightRecord night) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete this night?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await Get.find<NightController>().deleteNight(night.id);
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<NightController>();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Game nights')),
      body: Obx(() {
        if (controller.history.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text('Finished nights show up here.', textAlign: TextAlign.center, style: text.bodyLarge),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          itemCount: controller.history.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final night = controller.history[i];
            final standings = night.points.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
            return StaggerIn(
              index: i,
              child: Container(
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    leading: PlayerAvatar(name: night.winnerName, size: 40),
                    title: Text('${night.winnerName} won', style: text.titleLarge),
                    subtitle: Text('${_date(night.startedAt)}  ·  ${night.gamesPlayed.length} games', style: text.bodyMedium),
                    children: [
                      for (final e in standings)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(child: Text(night.playerNames[e.key] ?? '?', style: text.titleMedium)),
                              Text('${e.value}', style: text.titleMedium?.copyWith(color: AppColors.primaryShade)),
                            ],
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        night.gamesPlayed.map((k) => GameCatalog.all.any((g) => g.key == k) ? GameCatalog.byKey(k).name : k).join(', '),
                        style: text.bodyMedium,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => _confirmDelete(context, night),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Delete'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
