import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/groups_controller.dart';
import '../controllers/night_controller.dart';
import '../controllers/settings_controller.dart';
import '../models/player.dart';
import '../services/sync_service.dart';
import '../widgets/oddball_logo.dart';
import '../widgets/big_button.dart';
import '../widgets/count_up_text.dart';
import '../widgets/player_avatar.dart';
import '../widgets/press_scale.dart';
import 'game_host_screen.dart';
import 'history_screen.dart';
import 'library_screen.dart';
import 'packs_screen.dart';
import 'players_screen.dart';
import 'settings_screen.dart';

/// Entry screen. A returning group starts in two taps: tap the group, tap Play.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _startWith(PlayerGroup group) {
    final night = Get.find<NightController>();
    Get.find<GroupsController>().touch(group.id);
    night.startNight(group.players, familyMode: Get.find<SettingsController>().familyMode.value);
    Get.to(() => GameHostScreen(gameKey: night.nextGame()));
  }

  Future<void> _confirmDelete(BuildContext context, PlayerGroup group) async {
    final delete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Delete "${group.name}"?'),
        content: const Text('The saved names are removed from this phone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (delete == true) {
      Get.find<GroupsController>().delete(group.id);
      Get.snackbar('Group deleted', group.name, snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final groups = Get.find<GroupsController>();
    final night = Get.find<NightController>();
    final sync = Get.find<SyncService>();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            Row(
              children: [
                const Expanded(child: OddballWordmark()),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () => Get.to(() => const SettingsScreen()),
                  icon: const Icon(Icons.tune_rounded, size: 28),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Party games for one phone. Pass it round, keep your secret, guess the rest.', style: text.bodyLarge?.copyWith(color: AppColors.muted)),
            const SizedBox(height: 6),
            Obx(() => Text(sync.status.value, style: text.bodyMedium)),
            const SizedBox(height: 28),
            Obx(() {
              if (!night.active.value) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: BigButton(
                  label: 'Continue tonight (${night.players.length} players)',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () => Get.to(() => GameHostScreen(gameKey: night.nextGame())),
                ),
              );
            }),
            BigButton(
              label: 'Start a game night',
              icon: Icons.celebration_outlined,
              style: BigButtonStyle.primary,
              onPressed: () => Get.to(() => const PlayersScreen()),
            ),
            const SizedBox(height: 28),
            Obx(() {
              if (groups.groups.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your groups', style: text.titleLarge),
                  const SizedBox(height: 4),
                  Text('Tap to play. Press and hold to edit.', style: text.bodyMedium),
                  const SizedBox(height: 12),
                  for (var i = 0; i < groups.groups.length; i++)
                    StaggerIn(
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _GroupTile(
                          group: groups.groups[i],
                          onTap: () => _startWith(groups.groups[i]),
                          onEdit: () => Get.to(() => PlayersScreen(editGroup: groups.groups[i])),
                          onDelete: () => _confirmDelete(context, groups.groups[i]),
                        ),
                      ),
                    ),
                  const SizedBox(height: 18),
                ],
              );
            }),
            Row(
              children: [
                Expanded(child: _Tile(icon: Icons.grid_view_rounded, label: 'All games', onTap: () => Get.to(() => const LibraryScreen()))),
                const SizedBox(width: 10),
                Expanded(child: _Tile(icon: Icons.style_outlined, label: 'Word packs', onTap: () => Get.to(() => const PacksScreen()))),
                const SizedBox(width: 10),
                Expanded(child: _Tile(icon: Icons.emoji_events_outlined, label: 'History', onTap: () => Get.to(() => const HistoryScreen()))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.group, required this.onTap, required this.onEdit, required this.onDelete});

  final PlayerGroup group;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      onLongPress: onEdit,
      semanticsLabel: 'Play with ${group.name}',
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              height: 36,
              child: Stack(
                children: [
                  for (var i = 0; i < group.players.length && i < 3; i++)
                    Positioned(left: i * 20.0, child: PlayerAvatar(name: group.players[i].name, size: 36)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(group.name, style: Theme.of(context).textTheme.titleLarge),
                  Text(group.players.map((p) => p.name).join(', '),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Group options',
              color: AppColors.surfaceHigh,
              onSelected: (choice) => choice == 'edit' ? onEdit() : onDelete(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      semanticsLabel: label,
      child: Container(
        height: 96,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.primary, size: 28),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}
