import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/groups_controller.dart';
import '../controllers/night_controller.dart';
import '../controllers/settings_controller.dart';
import '../games/game_catalog.dart';
import '../models/game_info.dart';
import '../models/player.dart';
import '../services/sync_service.dart';
import '../widgets/oddball_logo.dart';
import '../widgets/player_avatar.dart';
import '../widgets/press_scale.dart';
import 'game_host_screen.dart';
import 'history_screen.dart';
import 'packs_screen.dart';
import 'players_screen.dart';
import 'settings_screen.dart';

/// Entry screen (DESIGN.md "Home"): one big start button for the chosen group,
/// the saved groups as chips, then every game as an illustrated tile.
/// Packs, History and Settings live in the burger menu.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GroupsController _groups = Get.find<GroupsController>();
  final NightController _night = Get.find<NightController>();

  /// The group the start button and the tiles play with. Null means "the most recent one".
  String? _selectedId;

  PlayerGroup? get _selected {
    if (_groups.groups.isEmpty) return null;
    return _groups.groups.firstWhereOrNull((g) => g.id == _selectedId) ?? _groups.groups.first;
  }

  void _beginNight(PlayerGroup group) {
    _groups.touch(group.id);
    _night.startNight(group.players, familyMode: Get.find<SettingsController>().familyMode.value);
  }

  void _startNight() {
    if (_night.active.value) {
      Get.to(() => GameHostScreen(gameKey: _night.nextGame()));
      return;
    }
    final group = _selected;
    if (group == null) {
      Get.to(() => const PlayersScreen());
      return;
    }
    _beginNight(group);
    Get.to(() => GameHostScreen(gameKey: _night.nextGame()));
  }

  void _playGame(GameInfo game) {
    if (_night.active.value && game.fits(_night.players.length)) {
      Get.to(() => GameHostScreen(gameKey: game.key));
      return;
    }
    final group = _selected;
    if (group != null && game.fits(group.players.length)) {
      _beginNight(group);
      Get.to(() => GameHostScreen(gameKey: game.key));
      return;
    }
    // No group yet, or this group is the wrong size for the game: pick players first.
    Get.to(() => PlayersScreen(startGameKey: game.key));
  }

  Future<void> _groupOptions(PlayerGroup group) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.background,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(group.name, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 4),
              Text(group.players.map((p) => p.name).join(', '), style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 18),
              _SheetAction(icon: Icons.edit_rounded, label: 'Edit group', onTap: () => Navigator.pop(context, 'edit')),
              const SizedBox(height: 10),
              _SheetAction(
                icon: Icons.delete_outline_rounded,
                label: 'Delete group',
                color: AppColors.danger,
                onTap: () => Navigator.pop(context, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'edit') {
      Get.to(() => PlayersScreen(editGroup: group));
      return;
    }
    final sure = await showDialog<bool>(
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
    if (sure == true) {
      _groups.delete(group.id);
      if (_selectedId == group.id) setState(() => _selectedId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sync = Get.find<SyncService>();
    return Scaffold(
      endDrawer: const _MenuDrawer(),
      body: SafeArea(
        child: Obx(() {
          final groups = _groups.groups.toList();
          final selected = _selected;
          final nightOn = _night.active.value;
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      const Expanded(child: OddballWordmark()),
                      Builder(
                        builder: (context) => _RoundIconButton(
                          icon: Icons.menu_rounded,
                          tooltip: 'Menu',
                          onTap: () => Scaffold.of(context).openEndDrawer(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                sliver: SliverToBoxAdapter(child: _SyncLine(status: sync.status.value)),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                sliver: SliverToBoxAdapter(
                  child: _StartButton(
                    title: nightOn ? 'CONTINUE TONIGHT' : 'START A GAME NIGHT',
                    detail: nightOn
                        ? '${_night.players.length} players · next game picked for you'
                        : selected == null
                            ? 'Add your players to begin'
                            : '${selected.name} · ${selected.players.length} players',
                    onTap: _startNight,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 10),
                sliver: SliverToBoxAdapter(child: Text('Groups', style: text.titleLarge)),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      for (final g in groups)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: _GroupChip(
                            group: g,
                            selected: g.id == selected?.id,
                            onTap: () => setState(() => _selectedId = g.id),
                            onLongPress: () => _groupOptions(g),
                          ),
                        ),
                      _NewGroupChip(onTap: () => Get.to(() => const PlayersScreen())),
                    ],
                  ),
                ),
              ),
              if (groups.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                  sliver: SliverToBoxAdapter(child: Text('Hold a group to edit it.', style: text.bodyMedium?.copyWith(fontSize: 13))),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                sliver: SliverToBoxAdapter(child: Text('Pick a game', style: text.titleLarge)),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.86,
                  ),
                  itemCount: GameCatalog.all.length,
                  itemBuilder: (context, i) {
                    final game = GameCatalog.all[i];
                    return _GameTile(game: game, onTap: () => _playGame(game));
                  },
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

/// The main action: a chunky red-orange block with a solid darker lip.
class _StartButton extends StatelessWidget {
  const _StartButton({required this.title, required this.detail, required this.onTap});

  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      semanticsLabel: '$title. $detail',
      child: Container(
        decoration: BoxDecoration(color: AppColors.primaryShade, borderRadius: BorderRadius.circular(26)),
        padding: const EdgeInsets.only(bottom: 6),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(26)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontFamily: AppTheme.font, fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white, height: 1.05)),
                    const SizedBox(height: 6),
                    Text(detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontFamily: AppTheme.font, fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFFFFE3D9))),
                  ],
                ),
              ),
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: const Icon(Icons.play_arrow_rounded, color: AppColors.primary, size: 34),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupChip extends StatelessWidget {
  const _GroupChip({required this.group, required this.selected, required this.onTap, required this.onLongPress});

  final PlayerGroup group;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final shown = group.players.take(3).toList();
    return PressScale(
      onTap: onTap,
      onLongPress: onLongPress,
      semanticsLabel: '${group.name}${selected ? ', selected' : ''}',
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.quick),
        curve: Motion.easeOut,
        padding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? AppColors.ink : AppColors.outline, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24.0 + (shown.length - 1) * 14,
              height: 28,
              child: Stack(
                children: [
                  for (var i = 0; i < shown.length; i++)
                    Positioned(left: i * 14.0, top: 2, child: PlayerAvatar(name: shown[i].name, size: 24)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              group.name,
              style: TextStyle(
                fontFamily: AppTheme.font,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewGroupChip extends StatelessWidget {
  const _NewGroupChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      semanticsLabel: 'New group',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.outline, width: 1.5),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 20, color: AppColors.ink),
            SizedBox(width: 6),
            Text('New group', style: TextStyle(fontFamily: AppTheme.font, fontSize: 15, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

/// One game: its illustration, its colour on the name label, and the player count.
class _GameTile extends StatelessWidget {
  const _GameTile({required this.game, required this.onTap});

  final GameInfo game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = GameStyle.of(game.key);
    final players = game.isDuo ? '2 players' : '${game.minPlayers}–${game.maxPlayers}';
    return PressScale(
      onTap: onTap,
      semanticsLabel: '${game.name}, $players',
      // One even outline all round; the art is clipped to the inside edge of that
      // outline so no page colour shows at the corners.
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: AppColors.ink.withValues(alpha: 0.14), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21),
            child: ColoredBox(
              color: style.color,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(GameStyle.tileArt(game.key), fit: BoxFit.cover, cacheWidth: 400),
                  Positioned(
                    left: 0,
                    top: 0,
                    right: 28,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                      decoration: BoxDecoration(
                        color: style.color,
                        borderRadius: const BorderRadius.only(bottomRight: Radius.circular(16)),
                      ),
                      child: Text(
                        game.name.toUpperCase(),
                        maxLines: 2,
                        style: TextStyle(
                          fontFamily: AppTheme.font,
                          fontSize: 14,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                          color: style.ink,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.person_rounded, size: 14, color: AppColors.ink),
                          const SizedBox(width: 3),
                          Text(players, style: const TextStyle(fontFamily: AppTheme.font, fontSize: 12, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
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

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: PressScale(
        onTap: onTap,
        semanticsLabel: tooltip,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.outline, width: 1.5),
          ),
          child: Icon(icon, color: AppColors.ink, size: 26),
        ),
      ),
    );
  }
}

/// The burger menu: the places you visit rarely.
class _MenuDrawer extends StatelessWidget {
  const _MenuDrawer();

  @override
  Widget build(BuildContext context) {
    void go(Widget Function() page) {
      Navigator.pop(context);
      Get.to(page);
    }

    return Drawer(
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(left: Radius.circular(28))),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Menu', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 18),
              _SheetAction(icon: Icons.style_rounded, label: 'Word packs', onTap: () => go(() => const PacksScreen())),
              const SizedBox(height: 10),
              _SheetAction(icon: Icons.emoji_events_rounded, label: 'History', onTap: () => go(() => const HistoryScreen())),
              const SizedBox(height: 10),
              _SheetAction(icon: Icons.tune_rounded, label: 'Settings', onTap: () => go(() => const SettingsScreen())),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({required this.icon, required this.label, required this.onTap, this.color = AppColors.ink});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      semanticsLabel: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.outline, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 14),
            Text(label, style: TextStyle(fontFamily: AppTheme.font, fontSize: 17, fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      ),
    );
  }
}

/// One quiet line under the header: a dot that says online or offline, then the detail.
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
          child: Text(status,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13)),
        ),
      ],
    );
  }
}
