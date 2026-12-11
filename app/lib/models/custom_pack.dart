/// A word pack written by the players. Stored on the phone first, then synced to the API.
class CustomPack {
  const CustomPack({
    required this.localId,
    required this.name,
    required this.items,
    required this.updatedAt,
    this.serverId,
    this.shareCode,
    this.needsSync = true,
    this.useInGames = true,
    this.isImported = false,
  });

  final String localId;
  final String name;
  final List<String> items;
  final DateTime updatedAt;

  /// Set once the API has stored the pack.
  final String? serverId;
  final String? shareCode;
  final bool needsSync;
  final bool useInGames;

  /// Imported from a friend's share code: read-only here.
  final bool isImported;

  String get deckKey => 'custom-$localId';

  CustomPack copyWith({
    String? name,
    List<String>? items,
    DateTime? updatedAt,
    String? serverId,
    String? shareCode,
    bool? needsSync,
    bool? useInGames,
  }) =>
      CustomPack(
        localId: localId,
        name: name ?? this.name,
        items: items ?? this.items,
        updatedAt: updatedAt ?? this.updatedAt,
        serverId: serverId ?? this.serverId,
        shareCode: shareCode ?? this.shareCode,
        needsSync: needsSync ?? this.needsSync,
        useInGames: useInGames ?? this.useInGames,
        isImported: isImported,
      );

  Map<String, dynamic> toJson() => {
        'localId': localId,
        'name': name,
        'items': items,
        'updatedAt': updatedAt.toIso8601String(),
        'serverId': serverId,
        'shareCode': shareCode,
        'needsSync': needsSync,
        'useInGames': useInGames,
        'isImported': isImported,
      };

  factory CustomPack.fromJson(Map<String, dynamic> json) => CustomPack(
        localId: json['localId'] as String,
        name: json['name'] as String,
        items: List<String>.from(json['items'] as List),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        serverId: json['serverId'] as String?,
        shareCode: json['shareCode'] as String?,
        needsSync: (json['needsSync'] as bool?) ?? true,
        useInGames: (json['useInGames'] as bool?) ?? true,
        isImported: (json['isImported'] as bool?) ?? false,
      );
}
