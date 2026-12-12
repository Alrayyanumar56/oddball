import 'package:get/get.dart';

import '../models/content.dart';
import '../models/custom_pack.dart';
import '../services/api_client.dart';
import '../services/content_repository.dart';
import '../services/storage_service.dart';

/// Custom word packs: saved on the phone first (works offline), then created,
/// updated or deleted on the API. Friends import a pack with its share code.
class PacksController extends GetxController {
  PacksController(this._storage, this._api, this._content);

  final StorageService _storage;
  final ApiClient _api;
  final ContentRepository _content;
  static const String _key = 'custom_packs';

  final packs = <CustomPack>[].obs;
  final busy = false.obs;

  /// Server ids of packs deleted while offline, removed on the next sync.
  final List<String> _pendingDeletes = [];

  void load() {
    final saved = _storage.readJson(_key);
    if (saved is Map) {
      packs.assignAll((saved['packs'] as List).map((p) => CustomPack.fromJson(Map<String, dynamic>.from(p as Map))));
      _pendingDeletes.addAll(List<String>.from(saved['pendingDeletes'] as List? ?? const []));
    }
    _publishDecks();
  }

  Future<void> _save() async {
    _publishDecks();
    await _storage.writeJson(_key, {
      'packs': packs.map((p) => p.toJson()).toList(),
      'pendingDeletes': _pendingDeletes,
    });
  }

  /// Packs marked "use in games" become Guess It decks.
  void _publishDecks() {
    _content.customDecks.clear();
    for (final pack in packs.where((p) => p.useInGames)) {
      _content.customDecks[pack.deckKey] = Deck(
        key: pack.deckKey,
        name: pack.name,
        label: 'Guess the ${pack.name}',
        version: 1,
        isCustom: true,
        items: {
          for (var i = 0; i < pack.items.length; i++)
            '${pack.deckKey}-$i': DeckItem(
              id: '${pack.deckKey}-$i',
              text: pack.items[i],
              tier: Tier.normal,
              regions: const ['*'],
              locale: 'en',
              familySafe: true,
            ),
        },
      );
    }
  }

  Future<CustomPack> create(String name, List<String> items) async {
    final pack = CustomPack(
      localId: StorageService.newId(),
      name: name.trim(),
      items: items.map((i) => i.trim()).where((i) => i.isNotEmpty).toList(),
      updatedAt: DateTime.now(),
    );
    packs.insert(0, pack);
    await _save();
    await _push(pack);
    return packs.firstWhere((p) => p.localId == pack.localId);
  }

  Future<void> edit(CustomPack pack, String name, List<String> items) async {
    final updated = pack.copyWith(
      name: name.trim(),
      items: items.map((i) => i.trim()).where((i) => i.isNotEmpty).toList(),
      updatedAt: DateTime.now(),
      needsSync: true,
    );
    _replace(updated);
    await _save();
    await _push(updated);
  }

  Future<void> toggleUse(CustomPack pack, bool use) async {
    _replace(pack.copyWith(useInGames: use));
    await _save();
  }

  Future<void> delete(CustomPack pack) async {
    packs.removeWhere((p) => p.localId == pack.localId);
    if (pack.serverId != null && !pack.isImported) _pendingDeletes.add(pack.serverId!);
    await _save();
    await syncPending();
  }

  /// Imports a friend's pack by its six-character share code.
  Future<String?> importByCode(String code) async {
    busy.value = true;
    try {
      final json = await _api.packByCode(code);
      final pack = CustomPack(
        localId: StorageService.newId(),
        name: json['name'] as String,
        items: List<String>.from(json['items'] as List),
        updatedAt: DateTime.now(),
        serverId: json['id'] as String,
        shareCode: json['shareCode'] as String,
        needsSync: false,
        isImported: true,
      );
      packs.insert(0, pack);
      await _save();
      return null;
    } on ApiException catch (e) {
      return e.statusCode == 404 ? 'No pack has that code.' : e.message;
    } finally {
      busy.value = false;
    }
  }

  /// Retries anything that could not reach the API before (offline edits and deletes).
  Future<void> syncPending() async {
    for (final id in List<String>.from(_pendingDeletes)) {
      try {
        await _api.deletePack(id);
        _pendingDeletes.remove(id);
      } on ApiException catch (e) {
        if (e.statusCode == 404 || e.statusCode == 403) _pendingDeletes.remove(id);
      }
    }
    for (final pack in packs.where((p) => p.needsSync && !p.isImported).toList()) {
      await _push(pack);
    }
    await _save();
  }

  Future<void> _push(CustomPack pack) async {
    if (pack.isImported) return;
    try {
      final json = pack.serverId == null
          ? await _api.createPack(pack.name, pack.items)
          : await _api.updatePack(pack.serverId!, pack.name, pack.items);
      _replace(pack.copyWith(serverId: json['id'] as String, shareCode: json['shareCode'] as String, needsSync: false));
      await _save();
    } on ApiException {
      // Stays marked needsSync and is retried on the next sync.
    }
  }

  void _replace(CustomPack pack) {
    final index = packs.indexWhere((p) => p.localId == pack.localId);
    if (index >= 0) packs[index] = pack;
  }
}
