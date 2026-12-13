import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/groups_controller.dart';
import '../controllers/night_controller.dart';
import '../controllers/settings_controller.dart';
import '../logic/validators.dart';
import '../models/player.dart';
import '../services/storage_service.dart';
import '../widgets/big_button.dart';
import '../widgets/player_avatar.dart';
import 'game_host_screen.dart';

/// Add tonight's players, optionally save them as a group, then play.
/// Also edits a saved group (rename, add or remove players).
class PlayersScreen extends StatefulWidget {
  const PlayersScreen({super.key, this.editGroup, this.startGameKey});

  final PlayerGroup? editGroup;

  /// Set when the group came from the game library: play this game first.
  final String? startGameKey;

  @override
  State<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends State<PlayersScreen> {
  final _nameController = TextEditingController();
  final _groupController = TextEditingController();
  final _focus = FocusNode();
  late final List<Player> _players = List.of(widget.editGroup?.players ?? const []);
  String? _nameError;
  String? _countError;

  bool get _editing => widget.editGroup != null;

  @override
  void initState() {
    super.initState();
    _groupController.text = widget.editGroup?.name ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _groupController.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add() {
    final error = Validators.playerName(_nameController.text, _players.map((p) => p.name).toList());
    if (error == null && _players.length >= Validators.maxPlayers) {
      setState(() => _nameError = Validators.playerCount(_players.length + 1));
      return;
    }
    setState(() {
      _nameError = error;
      _countError = null;
      if (error == null) {
        _players.add(Player(id: StorageService.newId(), name: _nameController.text.trim()));
        _nameController.clear();
      }
    });
    _focus.requestFocus();
  }

  void _remove(Player p) => setState(() => _players.remove(p));

  void _submit() {
    final countError = Validators.playerCount(_players.length);
    if (countError != null) {
      setState(() => _countError = countError);
      return;
    }
    final groups = Get.find<GroupsController>();
    final name = _groupController.text.trim().isEmpty ? _autoName() : _groupController.text.trim();
    if (_editing) {
      groups.updateGroup(widget.editGroup!.copyWith(name: name, players: _players));
      Get.back();
      Get.snackbar('Group saved', name, snackPosition: SnackPosition.BOTTOM);
      return;
    }
    // Saved automatically: the same people again reuse their group instead of adding a copy.
    final key = _rosterKey(_players);
    final existing = groups.groups.firstWhereOrNull((g) => _rosterKey(g.players) == key);
    if (existing != null) {
      if (_groupController.text.trim().isNotEmpty) groups.updateGroup(existing.copyWith(name: name));
      groups.touch(existing.id);
    } else {
      groups.create(name, _players);
    }
    final night = Get.find<NightController>();
    night.startNight(_players, familyMode: Get.find<SettingsController>().familyMode.value);
    Get.off(() => GameHostScreen(gameKey: widget.startGameKey ?? night.nextGame()));
  }

  /// "Najam, Aryan & 2 more" when nobody typed a group name.
  String _autoName() {
    final names = _players.map((p) => p.name).toList();
    if (names.length <= 2) return names.join(' & ');
    return '${names.take(2).join(', ')} & ${names.length - 2} more';
  }

  /// The same people in any order count as the same group.
  static String _rosterKey(List<Player> players) =>
      (players.map((p) => p.name.trim().toLowerCase()).toList()..sort()).join('|');

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit group' : "Who's playing?")),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameController,
                          focusNode: _focus,
                          autofocus: !_editing,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          maxLength: Validators.maxNameLength,
                          onSubmitted: (_) => _add(),
                          decoration: InputDecoration(hintText: 'Add a name', errorText: _nameError, counterText: ''),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 58,
                        child: BigButton(label: 'Add', expand: false, compact: true, icon: Icons.add, onPressed: _add),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_players.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Text('Add at least two players.', textAlign: TextAlign.center, style: text.bodyMedium),
                    ),
                  for (final p in _players)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
                        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
                        child: Row(
                          children: [
                            PlayerAvatar(name: p.name, size: 36),
                            const SizedBox(width: 12),
                            Expanded(child: Text(p.name, style: text.titleMedium)),
                            IconButton(tooltip: 'Remove ${p.name}', onPressed: () => _remove(p), icon: const Icon(Icons.close)),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (!_editing)
                    Obx(
                      () => SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Family friendly tonight'),
                        subtitle: const Text('Milder cards, nothing you would not say in front of elders'),
                        value: Get.find<SettingsController>().familyMode.value,
                        onChanged: Get.find<SettingsController>().setFamilyMode,
                      ),
                    ),
                  TextField(
                    controller: _groupController,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 24,
                    decoration: const InputDecoration(
                      hintText: 'Group name (optional), e.g. Cousins',
                      helperText: 'Saved automatically. Hold a group on Home to edit or delete it.',
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                children: [
                  if (_countError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_countError!, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
                    ),
                  BigButton(
                    label: _editing ? 'Save group' : 'Play with ${_players.length} players',
                    icon: _editing ? Icons.save_outlined : Icons.play_arrow_rounded,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
