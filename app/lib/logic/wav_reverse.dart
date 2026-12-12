import 'dart:typed_data';

/// Where the audio samples sit inside a WAV file.
class WavInfo {
  const WavInfo({required this.dataOffset, required this.dataLength, required this.blockAlign});

  final int dataOffset;
  final int dataLength;

  /// Bytes per sample frame (all channels). 2 for 16-bit mono.
  final int blockAlign;

  /// Walks the RIFF chunks to find "fmt " and "data". Extra chunks (LIST, etc.) are skipped.
  static WavInfo parse(Uint8List bytes) {
    final view = ByteData.sublistView(bytes);
    String tag(int at) => String.fromCharCodes(bytes.sublist(at, at + 4));
    if (bytes.length < 12 || tag(0) != 'RIFF' || tag(8) != 'WAVE') {
      throw const FormatException('Not a WAV file');
    }
    var offset = 12;
    var blockAlign = 2;
    while (offset + 8 <= bytes.length) {
      final id = tag(offset);
      final size = view.getUint32(offset + 4, Endian.little);
      final body = offset + 8;
      if (id == 'fmt ' && body + 14 <= bytes.length) {
        blockAlign = view.getUint16(body + 12, Endian.little);
      } else if (id == 'data') {
        final length = (body + size <= bytes.length) ? size : bytes.length - body;
        return WavInfo(dataOffset: body, dataLength: length - length % blockAlign, blockAlign: blockAlign);
      }
      // Chunks are padded to an even number of bytes.
      offset = body + size + (size.isOdd ? 1 : 0);
    }
    throw const FormatException('WAV file has no data chunk');
  }
}

/// Returns a copy of a PCM WAV file with its sound played backwards.
///
/// Reverse Audio Battle records a phrase, plays it backwards, records the
/// imitation and reverses that again. Reversing means reading whole sample
/// frames from the end to the start; the header is copied unchanged.
Uint8List reverseWav(Uint8List bytes) {
  final info = WavInfo.parse(bytes);
  final out = Uint8List.fromList(bytes);
  final frame = info.blockAlign;
  final frames = info.dataLength ~/ frame;
  for (var i = 0; i < frames; i++) {
    final from = info.dataOffset + (frames - 1 - i) * frame;
    final to = info.dataOffset + i * frame;
    out.setRange(to, to + frame, bytes, from);
  }
  return out;
}
