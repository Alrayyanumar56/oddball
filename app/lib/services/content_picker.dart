import 'dart:math';

import '../logic/shuffle_bag.dart';
import '../models/content.dart';
import 'content_repository.dart';
import 'event_outbox.dart';
import 'storage_service.dart';

/// Deals content to the games through persistent shuffle bags, so nothing
/// repeats on this phone until a whole deck has been played (NFR-09).
class ContentPicker {
  ContentPicker(this._content, this._storage, this._outbox);

  final ContentRepository _content;
  final StorageService _storage;
  final EventOutbox _outbox;
  final Map<String, ShuffleBag> _bags = {};

  ShuffleBag _bag(String key) => _bags.putIfAbsent(key, () {
        final saved = _storage.readJson('bag:$key');
        return saved is Map ? ShuffleBag.fromJson(Map<String, dynamic>.from(saved)) : ShuffleBag();
      });

  void _save(String key) => _storage.writeJson('bag:$key', _bags[key]!.toJson());

  /// Draws a deck item of the wanted tier, falling back to normal when that tier is empty.
  DeckItem? drawDeckItem(
    String deckKey,
    Tier tier,
    Random rng, {
    required String region,
    required bool familyMode,
    required Set<String> locales,
  }) {
    for (final t in [tier, Tier.normal, null]) {
      final eligible = _content.eligibleDeckItems(deckKey, region, familyMode, locales, tier: t);
      if (eligible.isEmpty) continue;
      final bagKey = 'deck:$deckKey:${t?.name ?? 'any'}';
      final id = _bag(bagKey).next(eligible, rng, weights: _content.itemWeights);
      _save(bagKey);
      if (id != null) return _content.deck(deckKey)!.items[id];
    }
    return null;
  }

  /// A player skipped an item they did not know: it goes to the back of the bag.
  void reroll(String deckKey, DeckItem item, {required String gameKey}) {
    final bagKey = 'deck:$deckKey:${item.tier.name}';
    _bag(bagKey).deferToEnd(item.id);
    _save(bagKey);
    _outbox.add('reroll', gameKey: gameKey, itemId: item.id);
  }

  WordPair? drawPair(Random rng, {required String region, required bool familyMode, required Set<String> locales}) {
    final eligible = _content.eligiblePairs(region, familyMode, locales);
    final id = _bag('pairs').next(eligible, rng);
    _save('pairs');
    return id == null ? null : _content.wordPairs[id];
  }

  TextEntry? drawPhrase(Random rng, {required String region, required bool familyMode, required Set<String> locales}) {
    final eligible = _content.eligiblePhrases(region, familyMode, locales);
    final id = _bag('phrases').next(eligible, rng);
    _save('phrases');
    return id == null ? null : _content.phrases[id];
  }

  /// Picks a deck for the next Guess It round, avoiding the one just used.
  String? pickDeck(Random rng, {String? avoid, required String region, required bool familyMode, required Set<String> locales}) {
    final options = _content.playableDecks
        .where((d) => d.key != avoid && _content.eligibleDeckItems(d.key, region, familyMode, locales).length >= 5)
        .map((d) => d.key)
        .toList();
    if (options.isEmpty) return avoid;
    return options[rng.nextInt(options.length)];
  }

  /// Random starting words for Word Chain (single words only).
  String startWord(Random rng) {
    final words = _content.decks.values
        .expand((d) => d.items.values)
        .where((i) => i.tier == Tier.normal && !i.text.contains(' ') && i.text.length >= 3)
        .map((i) => i.text)
        .toList();
    return words.isEmpty ? 'Apple' : words[rng.nextInt(words.length)];
  }

  void served(String gameKey, String itemId) => _outbox.add('serve', gameKey: gameKey, itemId: itemId);

  void guessed(String gameKey, String itemId) => _outbox.add('guessed', gameKey: gameKey, itemId: itemId);
}
