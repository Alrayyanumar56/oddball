import 'dart:async';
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

  Future<void> startRecording(String name) async {
    if (await _recorder.isRecording()) await _recorder.stop();
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1),
      path: await _path(name),
    );
  }

  /// Stops recording and returns the file path, or null if nothing was recorded.
  Future<String?> stopRecording() => _recorder.stop();

  /// Writes a reversed copy next to the original and returns its path.
  Future<String> reverseFile(String path) async {
    final bytes = await File(path).readAsBytes();
    final reversedPath = path.replaceFirst(RegExp(r'\.wav$'), '_reversed.wav');
    await File(reversedPath).writeAsBytes(reverseWav(bytes), flush: true);
    return reversedPath;
  }

  /// Plays a file and completes when it finishes (or after a safety timeout).
  Future<void> play(String path) async {
    await _player.stop();
    final done = _player.onPlayerComplete.first;
    await _player.play(DeviceFileSource(path));
    await done.timeout(const Duration(seconds: 12), onTimeout: () {});
  }

  Future<void> stopPlayback() => _player.stop();

  Future<void> dispose() async {
    await _player.dispose();
    await _recorder.dispose();
  }
}
