/// One person playing tonight. Names stay on the phone and are never uploaded.
class Player {
  const Player({required this.id, required this.name});

  final String id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory Player.fromJson(Map<String, dynamic> json) =>
      Player(id: json['id'] as String, name: json['name'] as String);

  @override
  bool operator ==(Object other) => other is Player && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A saved group of players, e.g. "Cousins" or "Uni friends".
class PlayerGroup {
  const PlayerGroup({required this.id, required this.name, required this.players, required this.updatedAt});

  final String id;
  final String name;
  final List<Player> players;
  final DateTime updatedAt;

  PlayerGroup copyWith({String? name, List<Player>? players, DateTime? updatedAt}) => PlayerGroup(
        id: id,
        name: name ?? this.name,
        players: players ?? this.players,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'players': players.map((p) => p.toJson()).toList(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory PlayerGroup.fromJson(Map<String, dynamic> json) => PlayerGroup(
        id: json['id'] as String,
        name: json['name'] as String,
        players: (json['players'] as List).map((p) => Player.fromJson(Map<String, dynamic>.from(p as Map))).toList(),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
}
