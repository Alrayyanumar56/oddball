import 'package:get/get.dart';

import 'api_client.dart';
import 'content_repository.dart';
import 'event_outbox.dart';

/// Brings content up to date with the API and uploads usage events (SDLC 6.5).
/// Runs in the background; the app never waits for it to play.
class SyncService extends GetxService {
  SyncService(this._api, this._content, this._outbox);

  final ApiClient _api;
  final ContentRepository _content;
  final EventOutbox _outbox;

  /// Short line for the home screen, e.g. "Content up to date".
  final status = 'Not synced yet'.obs;
  final syncing = false.obs;

  Future<void> sync({required String region}) async {
    if (syncing.value) return;
    syncing.value = true;
    status.value = 'Checking for new content...';
    try {
      final catalog = await _api.catalog();
      var changed = 0;
      for (final raw in catalog['decks'] as List) {
        final deck = Map<String, dynamic>.from(raw as Map);
        final key = deck['key'] as String;
        final serverVersion = (deck['version'] as num).toInt();
        final local = _content.versions[key] ?? 0;
        if (serverVersion > local) {
          final delta = await _api.deck(key, local);
          changed += (delta['items'] as List).length;
          _content.applyDeckDelta(delta);
        }
      }
      for (final kind in const ['word-pairs', 'phrases', 'prompts']) {
        final delta = await _api.list(kind, _content.versions[kind] ?? 0);
        changed += (delta['items'] as List).length;
        _content.applyListDelta(kind, delta);
      }
      _content.applyThemes(region, await _api.numberThemes(region));
      for (final key in _content.decks.keys.toList()) {
        _content.applyWeights(await _api.itemWeights(key));
      }
      await _content.saveCache();
      final sent = await _outbox.flush(_api);
      status.value = changed > 0
          ? '$changed new or updated cards downloaded'
          : sent > 0
              ? 'Content up to date'
              : 'Content up to date';
    } on ApiException catch (e) {
      status.value = 'Offline: playing with saved content (${e.message})';
    } catch (_) {
      status.value = 'Offline: playing with saved content';
    } finally {
      syncing.value = false;
    }
  }
}
