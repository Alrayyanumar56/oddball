import 'dart:math';

/// No-repeat picking (SDLC section 5.4).
///
/// Items are dealt from a shuffled order, one after another, so nothing repeats
/// until every eligible item has been served. When the order runs out it is
/// reshuffled, with the most recently served items pushed to the back so a
/// refill never repeats what was just played. Items players usually skip
/// (low weight) are often left out of a cycle, so they come up less often.
class ShuffleBag {
  ShuffleBag({List<String>? order, this.cursor = 0, List<String>? recent, Set<String>? known})
      : order = order ?? [],
        recent = recent ?? [],
        known = known ?? {};

  /// How many recently served items are held back after a refill.
  static const int holdBack = 20;

  List<String> order;
  int cursor;
  List<String> recent;

  /// Every id this bag has already placed in a cycle. Anything eligible but not
  /// known is new content and joins the current cycle straight away.
  Set<String> known;

  /// The next item to serve, or null when nothing is eligible.
  String? next(Set<String> eligible, Random rng, {Map<String, double> weights = const {}}) {
    if (eligible.isEmpty) return null;
    if (order.isEmpty) {
      _refill(eligible, rng, weights);
    } else {
      _sync(eligible, rng);
      if (cursor >= order.length) _refill(eligible, rng, weights);
    }
    if (order.isEmpty) return null;
    final id = order[cursor];
    cursor++;
    recent.add(id);
    if (recent.length > holdBack) recent.removeAt(0);
    return id;
  }

  /// Puts an item back later in the current cycle (used when a player rerolls it).
  void deferToEnd(String id) {
    final index = order.indexOf(id);
    if (index >= 0 && index < cursor) {
      order.removeAt(index);
      cursor--;
    } else if (index >= cursor) {
      order.removeAt(index);
    }
    order.add(id);
  }

  void _sync(Set<String> eligible, Random rng) {
    // Remove items that are no longer eligible (filters changed, content retired).
    final before = order.length;
    final keptBeforeCursor = order.take(cursor).where(eligible.contains).length;
    order = order.where(eligible.contains).toList();
    if (order.length != before) cursor = keptBeforeCursor;

    // Insert brand-new items at random positions in the part not yet served.
    for (final id in eligible) {
      if (known.contains(id)) continue;
      known.add(id);
      final position = cursor + rng.nextInt(order.length - cursor + 1);
      order.insert(position, id);
    }
  }

  void _refill(Set<String> eligible, Random rng, Map<String, double> weights) {
    var candidates = eligible.where((id) => rng.nextDouble() < (weights[id] ?? 1.0).clamp(0.05, 1.0)).toList();
    if (candidates.isEmpty) candidates = eligible.toList();
    candidates.shuffle(rng);
    known.addAll(eligible);
    final recentSet = recent.toSet();
    order = [
      ...candidates.where((id) => !recentSet.contains(id)),
      ...candidates.where(recentSet.contains),
    ];
    cursor = 0;
  }

  Map<String, dynamic> toJson() => {'order': order, 'cursor': cursor, 'recent': recent, 'known': known.toList()};

  factory ShuffleBag.fromJson(Map<String, dynamic> json) => ShuffleBag(
        order: List<String>.from(json['order'] as List),
        cursor: (json['cursor'] as num).toInt(),
        recent: List<String>.from(json['recent'] as List),
        known: Set<String>.from((json['known'] as List?) ?? const []),
      );
}
