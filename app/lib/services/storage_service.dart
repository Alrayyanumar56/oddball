import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Key-value persistence on the phone (groups, settings, history, bags, outbox).
/// Everything here survives closing and reopening the app.
class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static Future<StorageService> create() async => StorageService(await SharedPreferences.getInstance());

  dynamic readJson(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      // A corrupted value should not crash the app; start that key fresh.
      return null;
    }
  }

  Future<void> writeJson(String key, Object? value) => _prefs.setString(key, jsonEncode(value));

  Future<void> remove(String key) => _prefs.remove(key);

  /// Anonymous id for this install, created once. Sent with usage events and custom packs.
  String get installId {
    final existing = _prefs.getString('install_id');
    if (existing != null) return existing;
    final rng = Random.secure();
    final id = List.generate(16, (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    _prefs.setString('install_id', id);
    return id;
  }

  /// Short unique ids for players, groups and packs.
  static String newId() {
    final rng = Random.secure();
    return List.generate(8, (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }
}
