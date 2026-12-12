import 'dart:math';

import 'api_client.dart';
import 'storage_service.dart';

/// Usage events wait here, on the phone, until there is a connection (SDLC 6.5).
/// Each event has its own id, so an upload retried after a failure is never
/// counted twice by the server.
class EventOutbox {
  EventOutbox(this._storage) {
    final saved = _storage.readJson(_key);
    if (saved is List) _queue.addAll(saved.map((e) => Map<String, dynamic>.from(e as Map)));
  }

  static const String _key = 'outbox';
  static const int _maxQueued = 2000;
  static const int _batchSize = 100;

  final StorageService _storage;
  final List<Map<String, dynamic>> _queue = [];

  int get pending => _queue.length;

  void add(String type, {String? gameKey, String? itemId}) {
    _queue.add({
      'id': _uuid(),
      'type': type,
      if (gameKey != null) 'gameKey': gameKey,
      if (itemId != null) 'itemId': itemId,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
    if (_queue.length > _maxQueued) _queue.removeRange(0, _queue.length - _maxQueued);
    _storage.writeJson(_key, _queue);
  }

  /// Uploads queued events in batches. Stops at the first failure and keeps the rest.
  Future<int> flush(ApiClient api) async {
    var sent = 0;
    while (_queue.isNotEmpty) {
      final batch = _queue.take(_batchSize).toList();
      await api.postEvents(batch);
      _queue.removeRange(0, batch.length);
      sent += batch.length;
      await _storage.writeJson(_key, _queue);
    }
    return sent;
  }

  static String _uuid() {
    final rng = Random.secure();
    final b = List<int>.generate(16, (_) => rng.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40; // version 4
    b[8] = (b[8] & 0x3f) | 0x80; // variant
    String hex(int from, int to) => b.sublist(from, to).map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }
}
