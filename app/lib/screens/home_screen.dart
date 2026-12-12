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
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(child: OddballWordmark()),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: () => Get.to(() => const SettingsScreen()),
                  icon: const Icon(Icons.tune_rounded, size: 26, color: AppColors.muted),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Party games for one phone. Pass it round, keep your secret, guess the rest.',
                style: text.bodyLarge?.copyWith(color: AppColors.muted)),
            const SizedBox(height: 10),
            Obx(() => _SyncLine(status: sync.status.value)),
            const SizedBox(height: 32),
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
            Obx(() => BigButton(
                  label: groups.groups.isEmpty ? 'Start a game night' : 'New group',
                  icon: groups.groups.isEmpty ? Icons.play_arrow_rounded : Icons.group_add_outlined,
                  style: night.active.value || groups.groups.isNotEmpty ? BigButtonStyle.secondary : BigButtonStyle.primary,
                  onPressed: () => Get.to(() => const PlayersScreen()),
                )),
            Obx(() {
              if (groups.groups.isEmpty) return const SizedBox(height: 28);
              return Padding(
                padding: const EdgeInsets.only(top: 32, bottom: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your groups', style: text.titleLarge),
                    const SizedBox(height: 2),
                    Text('Tap a group to start. Hold to edit.', style: text.bodyMedium),
                    const SizedBox(height: 12),
                    for (var i = 0; i < groups.groups.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _GroupTile(
                          group: groups.groups[i],
                          onTap: () => _startWith(groups.groups[i]),
                          onEdit: () => Get.to(() => PlayersScreen(editGroup: groups.groups[i])),
                          onDelete: () => _confirmDelete(context, groups.groups[i]),
                        ),
                      ),
                  ],
                ),
              );
            }),
            _MenuList(items: [
              _MenuItem(Icons.grid_view_rounded, 'All games', 'Pick one game yourselves', () => Get.to(() => const LibraryScreen())),
              _MenuItem(Icons.style_outlined, 'Word packs', 'Your own words, shared by code', () => Get.to(() => const PacksScreen())),
              _MenuItem(Icons.emoji_events_outlined, 'History', 'Past nights and winners', () => Get.to(() => const HistoryScreen())),
            ]),
          ],
        ),
      ),
    );
  }
}

/// One quiet line under the tagline: a dot that says online or offline, then the detail.
class _SyncLine extends StatelessWidget {
  const _SyncLine({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final offline = status.startsWith('Offline') || status.startsWith('Not synced');
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: offline ? AppColors.muted : AppColors.success),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(status, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13)),
        ),
      ],
    );
  }
}

class _MenuItem {
  const _MenuItem(this.icon, this.label, this.detail, this.onTap);

  final IconData icon;
  final String label;
  final String detail;
  final VoidCallback onTap;
}

/// The secondary places, as one card of rows instead of a row of look-alike tiles.
class _MenuList extends StatelessWidget {
  const _MenuList({required this.items});

  final List<_MenuItem> items;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.6)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 64, color: AppColors.outline),
            PressScale(
              onTap: items[i].onTap,
              semanticsLabel: items[i].label,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Icon(items[i].icon, color: AppColors.primary, size: 26),
                    const SizedBox(width: 22),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(items[i].label, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                          Text(items[i].detail, style: text.bodyMedium?.copyWith(fontSize: 13)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                  ],
                ),
              ),
            ),
          ],
        ],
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
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.outline.withValues(alpha: 0.6)),
        ),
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
