import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../logic/undercover.dart';
import '../services/api_client.dart';
import '../services/storage_service.dart';

/// Player-facing settings. The region and language are guessed from the phone
/// on first launch, so most groups never need to open this screen.
class SettingsController extends GetxController {
  SettingsController(this._storage);

  final StorageService _storage;
  static const String _key = 'settings';
  static const List<String> supportedRegions = ['PK', 'IN', 'US', 'GB', 'AE', 'INTL'];

  final regionCode = 'INTL'.obs;

  /// Content language: "en" or "ur-Latn" (Roman Urdu). English content always stays in.
  final romanUrdu = false.obs;
  final familyMode = false.obs;
  final haptics = true.obs;
  final darkMode = false.obs;
  final music = true.obs;
  final sounds = true.obs;
  final apiBaseUrl = ApiClient.defaultBaseUrl.obs;

  /// Odd One Out: may Mr. White give the first clue? Off unless the group changes it.
  final whiteFirst = WhiteFirst.off.obs;

  /// Rounds per game. 0 means one round for each player, so everyone gets a turn.
  static const List<int> roundChoices = [1, 2, 3, 5, 0];
  final roundsPerGame = 3.obs;

  /// Odd One Out roles. -1 means "auto": the table size decides (see Undercover.roleCounts).
  final undercovers = (-1).obs;
  final mrWhites = (-1).obs;

  /// Difficulty per game key: 1 easy, 2 medium (the default), 3 hard, 4 extra hard.
  static const List<String> difficultyNames = ['Easy', 'Medium', 'Hard', 'Extra hard'];
  final difficulty = <String, int>{}.obs;
  int difficultyOf(String gameKey) => difficulty[gameKey] ?? 2;

  /// Games whose how-to-play cards were already shown on this phone.
  final tutorialsSeen = <String>{}.obs;

  /// Locales whose content can be dealt.
  Set<String> get locales => romanUrdu.value ? {'en', 'ur-Latn'} : {'en'};

  void load() {
    final saved = _storage.readJson(_key);
    if (saved is Map) {
      regionCode.value = (saved['regionCode'] as String?) ?? _detectRegion();
      romanUrdu.value = (saved['romanUrdu'] as bool?) ?? false;
      familyMode.value = (saved['familyMode'] as bool?) ?? false;
      haptics.value = (saved['haptics'] as bool?) ?? true;
      music.value = (saved['music'] as bool?) ?? true;
      darkMode.value = (saved['darkMode'] as bool?) ?? false;
      AppColors.dark = darkMode.value;
      sounds.value = (saved['sounds'] as bool?) ?? true;
      // An address saved from the emulator days (10.0.2.2) is unreachable on a
      // real phone, so treat it as "not set" and use the current default.
      final savedUrl = saved['apiBaseUrl'] as String?;
      apiBaseUrl.value = (savedUrl == null || savedUrl.contains('10.0.2.2')) ? ApiClient.defaultBaseUrl : savedUrl;
      whiteFirst.value = WhiteFirst.values.asNameMap()[saved['whiteFirst']] ?? WhiteFirst.off;
      final rounds = saved['roundsPerGame'];
      roundsPerGame.value = rounds is int && roundChoices.contains(rounds) ? rounds : 3;
      undercovers.value = (saved['undercovers'] as int?) ?? -1;
      mrWhites.value = (saved['mrWhites'] as int?) ?? -1;
      final diff = saved['difficulty'];
      if (diff is Map) {
        difficulty.assignAll({for (final e in diff.entries) '${e.key}': (e.value as num).toInt().clamp(1, 4)});
      }
      final seen = saved['tutorialsSeen'];
      if (seen is List) tutorialsSeen.assignAll(seen.whereType<String>());
    } else {
      regionCode.value = _detectRegion();
      romanUrdu.value = regionCode.value == 'PK';
      save();
    }
  }

  Future<void> save() => _storage.writeJson(_key, {
        'regionCode': regionCode.value,
        'romanUrdu': romanUrdu.value,
        'familyMode': familyMode.value,
        'haptics': haptics.value,
        'music': music.value,
        'darkMode': darkMode.value,
        'sounds': sounds.value,
        'apiBaseUrl': apiBaseUrl.value,
        'whiteFirst': whiteFirst.value.name,
        'roundsPerGame': roundsPerGame.value,
        'undercovers': undercovers.value,
        'mrWhites': mrWhites.value,
        'difficulty': Map<String, int>.from(difficulty),
        'tutorialsSeen': tutorialsSeen.toList(),
      });

  void setUndercovers(int value) {
    undercovers.value = value.clamp(-1, 3);
    save();
  }

  void setMrWhites(int value) {
    mrWhites.value = value.clamp(-1, 2);
    save();
  }

  void setDifficulty(String gameKey, int level) {
    difficulty[gameKey] = level.clamp(1, 4);
    save();
  }

  void markTutorialSeen(String gameKey) {
    if (tutorialsSeen.add(gameKey)) save();
  }

  void setRoundsPerGame(int value) {
    roundsPerGame.value = roundChoices.contains(value) ? value : 3;
    save();
  }

  void setRegion(String code) {
    regionCode.value = supportedRegions.contains(code) ? code : 'INTL';
    save();
  }

  void setRomanUrdu(bool value) {
    romanUrdu.value = value;
    save();
  }

  void setFamilyMode(bool value) {
    familyMode.value = value;
    save();
  }

  void setWhiteFirst(WhiteFirst value) {
    whiteFirst.value = value;
    save();
  }

  /// Swaps the page colours and rebuilds every screen with the new theme.
  void setDarkMode(bool value) {
    darkMode.value = value;
    AppColors.dark = value;
    Get.changeTheme(AppTheme.current);
    Get.forceAppUpdate();
    save();
  }

  void setMusic(bool value) {
    music.value = value;
    save();
  }

  void setSounds(bool value) {
    sounds.value = value;
    save();
  }

  void setHaptics(bool value) {
    haptics.value = value;
    save();
  }

  /// Returns an error message, or null when the address was saved.
  String? setApiBaseUrl(String value) {
    final trimmed = value.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https')) || uri.host.isEmpty) {
      return 'Enter a full address such as https://party-games-api.onrender.com';
    }
    apiBaseUrl.value = trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
    save();
    return null;
  }

  static String _detectRegion() {
    final country = WidgetsBinding.instance.platformDispatcher.locale.countryCode?.toUpperCase();
    return country != null && supportedRegions.contains(country) ? country : 'INTL';
  }
}
