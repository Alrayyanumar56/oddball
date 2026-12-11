/// Hidden content tiers (SDLC section 5.1). Players never see these names.
enum Tier {
  normal,
  wild,
  chaos;

  static Tier parse(String? value) => switch (value) {
        'wild' => Tier.wild,
        'chaos' => Tier.chaos,
        _ => Tier.normal,
      };
}

/// Fields shared by every piece of playable content.
abstract class ContentEntry {
  const ContentEntry({
    required this.id,
    required this.tier,
    required this.regions,
    required this.locale,
    required this.familySafe,
  });

  final String id;
  final Tier tier;
  final List<String> regions;
  final String locale;
  final bool familySafe;

  bool availableIn(String regionCode) => regions.contains('*') || regions.contains(regionCode);

  static List<String> readRegions(dynamic value) =>
      value is List ? value.map((e) => e.toString()).toList() : const ['*'];
}

/// A secret in a Guess It deck, e.g. "Dumpling".
class DeckItem extends ContentEntry {
  const DeckItem({
    required super.id,
    required this.text,
    required super.tier,
    required super.regions,
    required super.locale,
    required super.familySafe,
  });

  final String text;

  factory DeckItem.fromJson(Map<String, dynamic> json) => DeckItem(
        id: json['id'] as String,
        text: json['text'] as String,
        tier: Tier.parse(json['tier'] as String?),
        regions: ContentEntry.readRegions(json['regions']),
        locale: (json['locale'] as String?) ?? 'en',
        familySafe: (json['familySafe'] as bool?) ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'tier': tier.name,
        'regions': regions,
        'locale': locale,
        'familySafe': familySafe,
      };
}

/// A Guess It deck. Custom packs made by players become decks too.
class Deck {
  Deck({
    required this.key,
    required this.name,
    required this.label,
    required this.version,
    required this.items,
    this.isCustom = false,
  });

  final String key;
  final String name;

  /// Shown to everyone at the start of a round, e.g. "Guess the Food".
  final String label;
  int version;
  final Map<String, DeckItem> items;
  final bool isCustom;

  factory Deck.fromJson(Map<String, dynamic> json, {bool isCustom = false}) {
    final items = <String, DeckItem>{};
    for (final raw in (json['items'] as List? ?? const [])) {
      final item = DeckItem.fromJson(Map<String, dynamic>.from(raw as Map));
      items[item.id] = item;
    }
    return Deck(
      key: json['key'] as String,
      name: json['name'] as String,
      label: (json['label'] as String?) ?? 'Guess It',
      version: (json['version'] as num?)?.toInt() ?? 1,
      items: items,
      isCustom: isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'name': name,
        'label': label,
        'version': version,
        'items': items.values.map((i) => i.toJson()).toList(),
      };
}

/// Odd One Out pair: most players get one word, the odd player gets the other.
class WordPair extends ContentEntry {
  const WordPair({
    required super.id,
    required this.a,
    required this.b,
    required super.tier,
    required super.regions,
    required super.locale,
    required super.familySafe,
  });

  final String a;
  final String b;

  factory WordPair.fromJson(Map<String, dynamic> json) => WordPair(
        id: json['id'] as String,
        a: json['a'] as String,
        b: json['b'] as String,
        tier: Tier.parse(json['tier'] as String?),
        regions: ContentEntry.readRegions(json['regions']),
        locale: (json['locale'] as String?) ?? 'en',
        familySafe: (json['familySafe'] as bool?) ?? true,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'a': a, 'b': b, 'tier': tier.name, 'regions': regions, 'locale': locale, 'familySafe': familySafe};
}

/// A phrase for Reverse Audio Battle, or a "Stuck?" prompt (with a scope).
class TextEntry extends ContentEntry {
  const TextEntry({
    required super.id,
    required this.text,
    this.scope,
    required super.tier,
    required super.regions,
    required super.locale,
    required super.familySafe,
  });

  final String text;
  final String? scope;

  factory TextEntry.fromJson(Map<String, dynamic> json) => TextEntry(
        id: json['id'] as String,
        text: json['text'] as String,
        scope: json['scope'] as String?,
        tier: Tier.parse(json['tier'] as String?),
        regions: ContentEntry.readRegions(json['regions']),
        locale: (json['locale'] as String?) ?? 'en',
        familySafe: (json['familySafe'] as bool?) ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        if (scope != null) 'scope': scope,
        'tier': tier.name,
        'regions': regions,
        'locale': locale,
        'familySafe': familySafe,
      };
}
