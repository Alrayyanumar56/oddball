import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'api_client.dart';
import 'content_repository.dart';
import 'event_outbox.dart';

/// Brings content up to date with the API and uploads usage events (SDLC 6.5).
/// Runs in the background; the app never waits for it to play.
class SyncService extends GetxService with WidgetsBindingObserver {
  SyncService(this._api, this._content, this._outbox);

  final ApiClient _api;
  final ContentRepository _content;
  final EventOutbox _outbox;

  /// Short line for the home screen, e.g. "Content up to date".
  final status = 'Not synced yet'.obs;
  final syncing = false.obs;

  /// Retries after a failed sync, and again whenever the app comes back to the screen.
  static const Duration _retryEvery = Duration(minutes: 3);
  String? _region;
  Timer? _retry;
  bool _observing = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _region != null && !isUpToDate) sync(region: _region!);
  }

  bool get isUpToDate => status.value == 'Content up to date' || status.value.contains('downloaded');

  /// Syncs content. A sleeping server gets three tries (it wakes in under a
  /// minute); if it still cannot be reached the saved content is used and the
  /// app quietly tries again later. Bundled content means play never waits.
  Future<void> sync({required String region}) async {
    _region = region;
    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    }
    if (syncing.value) return;
    _retry?.cancel();
    const waits = [Duration.zero, Duration(seconds: 6), Duration(seconds: 15)];
    for (var attempt = 0; attempt < waits.length; attempt++) {
      await Future<void>.delayed(waits[attempt]);
      final ok = await _syncOnce(region, attempt);
      if (ok) return;
    }
    status.value = 'Using saved content. Will check again soon';
    _retry = Timer(_retryEvery, () => sync(region: region));
  }

  Future<bool> _syncOnce(String region, int attempt) async {
    syncing.value = true;
    status.value = attempt == 0 ? 'Checking for new content...' : 'Waking the content server...';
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
      await _outbox.flush(_api);
      status.value = changed > 0 ? '$changed new or updated cards downloaded' : 'Content up to date';
      return true;
    } catch (_) {
      return false;
    } finally {
      syncing.value = false;
    }
  }

  @override
  void onClose() {
    _retry?.cancel();
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
