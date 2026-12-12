import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../models/content.dart';
import '../models/number_theme.dart';
import '../models/region.dart';

/// Holds all playable content on the phone.
///
/// It starts from the packs bundled in assets/content (so the app plays offline
/// from the first launch), then applies whatever the API has changed since,
/// which is cached in a file and reapplied on every start.
class ContentRepository {
  final Map<String, Region> regions = {};
  final Map<String, NumberTheme> themes = {};
  final Map<String, Deck> decks = {};
  final Map<String, WordPair> wordPairs = {};
  final Map<String, TextEntry> phrases = {};
  final Map<String, TextEntry> prompts = {};

  /// Decks built from the players' own word packs (managed by PacksController).
  final Map<String, Deck> customDecks = {};

  /// Version of each list the phone holds: deck keys plus word-pairs, phrases, prompts.
  final Map<String, int> versions = {};

  /// Skip-aware selection weights from the API, by item id (SDLC 5.5).
  final Map<String, double> itemWeights = {};

  /// Themes resolved by the API for one region (overrides the bundled ranges).
  final Map<String, List<dynamic>> _syncedThemes = {};

  Future<void> load() async {
    await _loadBundled();
    await _loadCache();
  }

  Future<void> _loadBundled() async {
    Future<dynamic> asset(String path) async => jsonDecode(await rootBundle.loadString(path));

    final regionsJson = await asset('assets/content/regions.json') as Map;
    for (final r in regionsJson['regions'] as List) {
      final region = Region.fromJson(Map<String, dynamic>.from(r as Map));
      regions[region.code] = region;
    }

    final themesJson = await asset('assets/content/number-themes.json') as Map;
    for (final t in themesJson['themes'] as List) {
      final theme = NumberTheme.fromJson(Map<String, dynamic>.from(t as Map));
      themes[theme.key] = theme;
    }

    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final deckFiles = manifest.listAssets().where((a) => a.startsWith('assets/content/decks/') && a.endsWith('.json'));
    for (final file in deckFiles) {
      final deck = Deck.fromJson(Map<String, dynamic>.from(await asset(file) as Map));
      decks[deck.key] = deck;
      versions[deck.key] = deck.version;
    }

    final pairs = await asset('assets/content/word-pairs.json') as Map;
    for (final p in pairs['pairs'] as List) {
      final pair = WordPair.fromJson(Map<String, dynamic>.from(p as Map));
      wordPairs[pair.id] = pair;
    }
    versions['word-pairs'] = (pairs['version'] as num?)?.toInt() ?? 1;

    final phraseJson = await asset('assets/content/phrases.json') as Map;
    for (final p in phraseJson['phrases'] as List) {
      final phrase = TextEntry.fromJson(Map<String, dynamic>.from(p as Map));
      phrases[phrase.id] = phrase;
    }
    versions['phrases'] = (phraseJson['version'] as num?)?.toInt() ?? 1;

    final promptJson = await asset('assets/content/prompts.json') as Map;
    for (final p in promptJson['prompts'] as List) {
      final prompt = TextEntry.fromJson(Map<String, dynamic>.from(p as Map));
      prompts[prompt.id] = prompt;
    }
    versions['prompts'] = (promptJson['version'] as num?)?.toInt() ?? 1;
  }

  // Synced changes ------------------------------------------------------------

  /// Applies a deck delta from GET /api/v1/decks/{key}?since=.
  void applyDeckDelta(Map<String, dynamic> json) {
    final key = json['key'] as String;
    final deck = decks[key] ??
        Deck(key: key, name: json['name'] as String, label: json['label'] as String, version: 0, items: {});
    for (final raw in json['items'] as List) {
      final item = DeckItem.fromJson(Map<String, dynamic>.from(raw as Map));
      deck.items[item.id] = item;
    }
    for (final id in json['removedIds'] as List) {
      deck.items.remove(id);
    }
    deck.version = (json['version'] as num).toInt();
    decks[key] = deck;
    versions[key] = deck.version;
  }

  /// Applies a word-pairs, phrases or prompts delta.
  void applyListDelta(String kind, Map<String, dynamic> json) {
    for (final raw in json['items'] as List) {
      final map = Map<String, dynamic>.from(raw as Map);
      switch (kind) {
        case 'word-pairs':
          final pair = WordPair.fromJson(map);
          wordPairs[pair.id] = pair;
        case 'phrases':
          final phrase = TextEntry.fromJson(map);
          phrases[phrase.id] = phrase;
        case 'prompts':
          final prompt = TextEntry.fromJson(map);
          prompts[prompt.id] = prompt;
      }
    }
    for (final id in (json['removedIds'] as List).cast<String>()) {
      wordPairs.remove(id);
      phrases.remove(id);
      prompts.remove(id);
    }
    versions[kind] = (json['version'] as num).toInt();
  }

  void applyThemes(String region, List<dynamic> json) {
    _syncedThemes[region] = json;
  }

  void applyWeights(List<dynamic> json) {
    for (final raw in json) {
      final map = Map<String, dynamic>.from(raw as Map);
      itemWeights[map['itemId'] as String] = (map['weight'] as num).toDouble();
    }
  }

  /// The theme to play in a region: the API's resolved copy when synced, else the bundled one.
  NumberTheme theme(String key, String regionCode) {
    final synced = _syncedThemes[regionCode];
    if (synced != null) {
      for (final raw in synced) {
        final map = Map<String, dynamic>.from(raw as Map);
        if (map['key'] == key) return NumberTheme.fromJson(map);
      }
    }
    return themes[key]!;
  }

  Region region(String code) => regions[code] ?? regions['INTL'] ?? Region.international;

  // Queries used by the games ---------------------------------------------------

  Iterable<Deck> get playableDecks => [...decks.values, ...customDecks.values];

  Deck? deck(String key) => decks[key] ?? customDecks[key];

  bool _fits(ContentEntry e, String region, bool familyMode, Set<String> locales) =>
      e.availableIn(region) && (!familyMode || e.familySafe) && locales.contains(e.locale);

  /// Ids of a deck's items this group can play, optionally only one tier.
  Set<String> eligibleDeckItems(String deckKey, String region, bool familyMode, Set<String> locales, {Tier? tier}) {
    final d = deck(deckKey);
    if (d == null) return {};
    return d.items.values
        .where((i) => (d.isCustom || _fits(i, region, familyMode, locales)) && (tier == null || i.tier == tier))
        .map((i) => i.id)
        .toSet();
  }

  Set<String> eligiblePairs(String region, bool familyMode, Set<String> locales) =>
      wordPairs.values.where((p) => _fits(p, region, familyMode, locales)).map((p) => p.id).toSet();

  Set<String> eligiblePhrases(String region, bool familyMode, Set<String> locales) =>
      phrases.values.where((p) => _fits(p, region, familyMode, locales)).map((p) => p.id).toSet();

  List<String> promptsFor(String scope, String region, bool familyMode) => prompts.values
      .where((p) => p.scope == scope && p.availableIn(region) && (!familyMode || p.familySafe))
      .map((p) => p.text)
      .toList();

  // Cache ----------------------------------------------------------------------

  Future<File> _cacheFile() async => File('${(await getApplicationDocumentsDirectory()).path}/content_cache.json');

  Future<void> _loadCache() async {
    try {
      final file = await _cacheFile();
      if (!await file.exists()) return;
      final json = Map<String, dynamic>.from(jsonDecode(await file.readAsString()) as Map);
      for (final raw in (json['decks'] as List? ?? const [])) {
        applyDeckDelta(Map<String, dynamic>.from(raw as Map));
      }
      for (final kind in const ['word-pairs', 'phrases', 'prompts']) {
        final list = json[kind];
        if (list is Map) applyListDelta(kind, Map<String, dynamic>.from(list));
      }
      final themesJson = json['themes'];
      if (themesJson is Map) {
        themesJson.forEach((region, list) => _syncedThemes[region as String] = list as List);
      }
      final weights = json['weights'];
      if (weights is Map) {
        weights.forEach((id, w) => itemWeights[id as String] = (w as num).toDouble());
      }
    } catch (_) {
      // A broken cache only means re-downloading; the bundled content still plays.
    }
  }

  /// Saves everything synced so far, so it is still there after a restart.
  Future<void> saveCache() async {
    final json = {
      'decks': [
        for (final d in decks.values)
          {
            'key': d.key,
            'name': d.name,
            'label': d.label,
            'version': d.version,
            'items': d.items.values.map((i) => i.toJson()).toList(),
            'removedIds': const <String>[],
          },
      ],
      'word-pairs': {
        'version': versions['word-pairs'] ?? 1,
        'items': wordPairs.values.map((p) => p.toJson()).toList(),
        'removedIds': const <String>[],
      },
      'phrases': {
        'version': versions['phrases'] ?? 1,
        'items': phrases.values.map((p) => p.toJson()).toList(),
        'removedIds': const <String>[],
      },
      'prompts': {
        'version': versions['prompts'] ?? 1,
        'items': prompts.values.map((p) => p.toJson()).toList(),
        'removedIds': const <String>[],
      },
      'themes': _syncedThemes,
      'weights': itemWeights,
    };
    final file = await _cacheFile();
    await file.writeAsString(jsonEncode(json));
  }
}
