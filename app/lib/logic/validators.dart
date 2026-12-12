/// Input rules shared by the screens. The API checks the same rules for packs.
class Validators {
  static const int maxNameLength = 16;
  static const int minPlayers = 2;
  static const int maxPlayers = 12;
  static const int maxPackNameLength = 40;
  static const int minPackWords = 5;
  static const int maxPackWords = 200;
  static const int maxWordLength = 30;

  /// Returns an error message, or null when the name is fine.
  static String? playerName(String name, List<String> existingNames) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Type a name first.';
    if (trimmed.length > maxNameLength) return 'Keep names to $maxNameLength characters.';
    final lower = trimmed.toLowerCase();
    if (existingNames.any((n) => n.trim().toLowerCase() == lower)) return '$trimmed is already playing.';
    return null;
  }

  static String? playerCount(int count) {
    if (count < minPlayers) return 'Add at least $minPlayers players.';
    if (count > maxPlayers) return 'Up to $maxPlayers players can play.';
    return null;
  }

  static String? packName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Give the pack a name.';
    if (trimmed.length > maxPackNameLength) return 'Keep the name to $maxPackNameLength characters.';
    return null;
  }

  /// Returns every problem with the words; empty when they are fine.
  static List<String> packWords(List<String> words) {
    final cleaned = words.map((w) => w.trim()).toList();
    final problems = <String>[];
    if (cleaned.any((w) => w.isEmpty)) problems.add('Remove empty lines.');
    final nonEmpty = cleaned.where((w) => w.isNotEmpty).toList();
    if (nonEmpty.length < minPackWords) problems.add('Add at least $minPackWords words.');
    if (nonEmpty.length > maxPackWords) problems.add('A pack can hold up to $maxPackWords words.');
    final long = nonEmpty.where((w) => w.length > maxWordLength).toList();
    if (long.isNotEmpty) problems.add('Shorten: ${long.join(', ')} (max $maxWordLength characters).');
    final seen = <String>{};
    final duplicates = <String>{};
    for (final w in nonEmpty) {
      if (!seen.add(w.toLowerCase())) duplicates.add(w);
    }
    if (duplicates.isNotEmpty) problems.add('Remove duplicates: ${duplicates.join(', ')}.');
    return problems;
  }
}
