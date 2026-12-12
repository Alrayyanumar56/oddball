import 'package:get/get.dart';

import '../models/player.dart';
import '../services/storage_service.dart';

/// Saved groups ("Cousins", "Uni friends"): create, read, update and delete,
/// stored on the phone so a returning group starts in two taps.
class GroupsController extends GetxController {
  GroupsController(this._storage);

  final StorageService _storage;
  static const String _key = 'groups';

  final groups = <PlayerGroup>[].obs;

  void load() {
    final saved = _storage.readJson(_key);
    if (saved is List) {
      groups.assignAll(saved.map((g) => PlayerGroup.fromJson(Map<String, dynamic>.from(g as Map))));
      _sort();
    }
  }

  Future<void> _save() => _storage.writeJson(_key, groups.map((g) => g.toJson()).toList());

  void _sort() => groups.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  PlayerGroup create(String name, List<Player> players) {
    final group = PlayerGroup(id: StorageService.newId(), name: name.trim(), players: players, updatedAt: DateTime.now());
    groups.insert(0, group);
    _save();
    return group;
  }

  void updateGroup(PlayerGroup group) {
    final index = groups.indexWhere((g) => g.id == group.id);
    if (index < 0) return;
    groups[index] = group.copyWith(updatedAt: DateTime.now());
    _sort();
    _save();
  }

  /// Moves a group to the top of the list when it starts a night.
  void touch(String id) {
    final index = groups.indexWhere((g) => g.id == id);
    if (index < 0) return;
    groups[index] = groups[index].copyWith(updatedAt: DateTime.now());
    _sort();
    _save();
  }

  void delete(String id) {
    groups.removeWhere((g) => g.id == id);
    _save();
  }
}
