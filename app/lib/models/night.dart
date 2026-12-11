/// A finished game night, kept in the history list.
class NightRecord {
  const NightRecord({
    required this.id,
    required this.startedAt,
    required this.endedAt,
    required this.playerNames,
    required this.points,
    required this.gamesPlayed,
  });

  final String id;
  final DateTime startedAt;
  final DateTime endedAt;

  /// Player id to name, so history survives renamed groups.
  final Map<String, String> playerNames;

  /// Player id to night points.
  final Map<String, int> points;
  final List<String> gamesPlayed;

  String get winnerName {
    if (points.isEmpty) return '-';
    final best = points.entries.reduce((a, b) => b.value > a.value ? b : a);
    return playerNames[best.key] ?? '-';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt.toIso8601String(),
        'playerNames': playerNames,
        'points': points,
        'gamesPlayed': gamesPlayed,
      };

  factory NightRecord.fromJson(Map<String, dynamic> json) => NightRecord(
        id: json['id'] as String,
        startedAt: DateTime.parse(json['startedAt'] as String),
        endedAt: DateTime.parse(json['endedAt'] as String),
        playerNames: Map<String, String>.from(json['playerNames'] as Map),
        points: (json['points'] as Map).map((k, v) => MapEntry(k as String, (v as num).toInt())),
        gamesPlayed: List<String>.from(json['gamesPlayed'] as List),
      );
}
