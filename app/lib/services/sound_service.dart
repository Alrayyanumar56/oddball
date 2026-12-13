import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../controllers/settings_controller.dart';

/// Short sound effects. Files are made by tool/make_sounds.js.
enum Sfx { tap, toggleOn, toggleOff, reveal, card, success, fail, win }

/// Music loops: calm on the home screens, lighter during games.
enum Music { home, game, none }

/// Background music plus sound effects, both switchable in Settings.
/// Effects mix over the music instead of pausing it, and everything goes quiet
/// when the app leaves the screen.
class SoundService with WidgetsBindingObserver {
  SoundService(this._settings);

  final SettingsController _settings;
  final AudioPlayer _music = AudioPlayer(playerId: 'music');

  /// A few players so quick taps can overlap instead of cutting each other off.
  final List<AudioPlayer> _sfx = List.generate(4, (i) => AudioPlayer(playerId: 'sfx$i'));
  int _next = 0;

  Music _wanted = Music.home;
  Music _playing = Music.none;
  bool _foreground = true;

  /// How many game screens are open; music is the game loop while any is.
  int _openGames = 0;

  static const double _musicVolume = 0.32;
  static const double _sfxVolume = 0.8; // the files themselves are mixed quiet

  Future<void> init() async {
    // Let effects play over the music (and over other apps) without stealing audio focus.
    await AudioPlayer.global.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    await _music.setReleaseMode(ReleaseMode.loop);
    await _music.setVolume(_musicVolume);
    for (final p in _sfx) {
      await p.setPlayerMode(PlayerMode.lowLatency);
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setVolume(_sfxVolume);
    }
    WidgetsBinding.instance.addObserver(this);
    ever(_settings.music, (_) => _apply());
    await _apply();
  }

  /// Plays an effect unless sounds are off.
  void play(Sfx sound) {
    if (!_settings.sounds.value || !_foreground) return;
    final player = _sfx[_next];
    _next = (_next + 1) % _sfx.length;
    player.stop().then((_) => player.play(AssetSource('audio/sfx_${sound.name}.wav'))).catchError((_) {});
  }

  /// Called by a game screen when it opens. [silent] is for games that use the
  /// microphone or speaker themselves (Reverse Audio).
  void gameOpened({bool silent = false}) {
    _openGames++;
    _wanted = silent ? Music.none : Music.game;
    _apply();
  }

  void gameClosed() {
    _openGames = (_openGames - 1).clamp(0, 99);
    if (_openGames == 0) {
      _wanted = Music.home;
      _apply();
    }
  }

  Future<void> _apply() async {
    final target = _settings.music.value && _foreground ? _wanted : Music.none;
    if (target == _playing) return;
    _playing = target;
    try {
      if (target == Music.none) {
        await _music.pause();
      } else {
        await _music.play(AssetSource('audio/music_${target.name}.wav'), volume: _musicVolume);
      }
    } catch (_) {
      // Audio is a nice-to-have: never let it break the game.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _playing = Music.none;
      _music.pause();
    } else {
      _apply();
    }
  }
}

/// Plays [sound] if the sound service is running (it is not in widget tests).
void playSfx(Sfx sound) {
  if (Get.isRegistered<SoundService>()) Get.find<SoundService>().play(sound);
}
