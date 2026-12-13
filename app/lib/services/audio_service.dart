import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../logic/wav_reverse.dart';

/// Records short WAV clips, reverses them on the phone and plays them back.
/// The phone is both microphone and speaker, so the whole group plays around it.
class AudioService {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  /// Longest clip a player can record.
  static const Duration maxClip = Duration(seconds: 5);

  Future<bool> hasPermission() => _recorder.hasPermission();

  Future<String> _path(String name) async => '${(await getTemporaryDirectory()).path}/$name.wav';

  /// 16 kHz mono WAV, recorded on the phone's own microphone.
  ///
  /// A party is noisy: a notification, a call screen or another app taking audio
  /// focus must not silently pause the take (the plugin's default), and a Bluetooth
  /// headset or a route change must not leave the recorder waiting or paused.
  static const RecordConfig _config = RecordConfig(
    encoder: AudioEncoder.wav,
    sampleRate: 16000,
    numChannels: 1,
    audioInterruption: AudioInterruptionMode.none,
    audioRouteChange: AudioRouteChangeMode.follow,
    androidConfig: AndroidRecordConfig(manageBluetooth: false),
  );

  /// Starts recording to a temporary WAV file.
  ///
  /// Throws if the microphone cannot start, or does not start within a few seconds,
  /// so the game can tell the player instead of sitting there doing nothing.
  Future<void> startRecording(String name) async {
    if (await _recorder.isRecording()) await _recorder.stop();
    await _recorder.start(_config, path: await _path(name)).timeout(const Duration(seconds: 6));
  }

  /// Drops a take that failed to start or is no longer wanted. Never throws.
  Future<void> cancelRecording() async {
    try {
      await _recorder.cancel();
    } catch (_) {}
  }

  /// Stops recording and returns the file path, or null if nothing was recorded.
  /// The file's header is rewritten with its real sizes so every player accepts it.
  Future<String?> stopRecording() async {
    final path = await _recorder.stop();
    if (path == null) return null;
    final file = File(path);
    if (!await file.exists() || await file.length() <= 44) return null;
    await file.writeAsBytes(repairWav(await file.readAsBytes()), flush: true);
    return path;
  }

  /// Writes a reversed copy next to the original and returns its path.
  Future<String> reverseFile(String path) async {
    final bytes = await File(path).readAsBytes();
    final reversedPath = path.replaceFirst(RegExp(r'\.wav$'), '_reversed.wav');
    await File(reversedPath).writeAsBytes(reverseWav(bytes), flush: true);
    return reversedPath;
  }

  /// Plays a file and completes when it finishes (or after a safety timeout).
  ///
  /// Some Android players report an error after (or while) a short WAV has played;
  /// the group heard it, so that is not a failure. Only a clip that never started
  /// playing throws.
  Future<void> play(String path) async {
    var started = false;
    final sub = _player.onPlayerStateChanged.listen((s) {
      if (s == PlayerState.playing) started = true;
    });
    try {
      await _player.stop();
      await _player.setReleaseMode(ReleaseMode.stop);
      final done = _player.onPlayerComplete.first;
      await _player.play(DeviceFileSource(path, mimeType: 'audio/wav'));
      started = true;
      await done.timeout(const Duration(seconds: 12), onTimeout: () {});
    } catch (_) {
      if (!started) rethrow;
    } finally {
      await sub.cancel();
    }
  }

  Future<void> stopPlayback() => _player.stop();

  Future<void> dispose() async {
    await _player.dispose();
    await _recorder.dispose();
  }
}
