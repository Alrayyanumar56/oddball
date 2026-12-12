import 'dart:math';

import 'package:get/get.dart';

import '../controllers/night_controller.dart';
import '../controllers/settings_controller.dart';
import '../logic/spice.dart';
import '../models/player.dart';
import '../models/region.dart';
import '../services/audio_service.dart';
import '../services/content_picker.dart';
import '../services/content_repository.dart';

/// What every game needs: tonight's players, content, settings and a way to
/// hand back the block's scores. Games stay free of navigation logic.
class GameContext {
  GameContext({required this.gameKey, required this.onComplete})
      : night = Get.find<NightController>(),
        settings = Get.find<SettingsController>(),
        content = Get.find<ContentRepository>(),
        picker = Get.find<ContentPicker>();

  final String gameKey;

  /// Called once with each player's raw score for the block.
  final void Function(Map<String, int> scores) onComplete;
  final NightController night;
  final SettingsController settings;
  final ContentRepository content;
  final ContentPicker picker;

  List<Player> get players => night.players;
  Random get rng => night.rng;
  Spice get spice => night.spice;
  String get regionCode => settings.regionCode.value;
  Region get region => content.region(regionCode);
  bool get familyMode => settings.familyMode.value;
  Set<String> get locales => settings.locales;

  AudioService get audio => Get.find<AudioService>();

  /// How many rounds this game plays, from the group's choice. "Everyone" means one
  /// round per player, so every player gets a turn holding the secret.
  int get rounds {
    final chosen = settings.roundsPerGame.value;
    return chosen == 0 ? players.length : chosen;
  }

  Map<String, String> get names => {for (final p in players) p.id: p.name};

  /// Starts every player on zero so nobody is missing from the results.
  Map<String, int> emptyScores() => {for (final p in players) p.id: 0};
}
