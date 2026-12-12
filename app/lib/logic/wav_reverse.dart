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
        // A recorder that never finalised its header leaves the size as 0 or 0xFFFFFFFF.
        // Either way the samples run to the end of the file.
        final length = (size == 0 || body + size > bytes.length) ? bytes.length - body : size;
        return WavInfo(dataOffset: body, dataLength: length - length % blockAlign, blockAlign: blockAlign);
      }
      // Chunks are padded to an even number of bytes.
      offset = body + size + (size.isOdd ? 1 : 0);
    }
    throw const FormatException('WAV file has no data chunk');
  }
}

/// Writes the true sizes into the RIFF and data headers. Players such as Android's
/// MediaPlayer refuse a file whose header says it is empty or endless.
void _writeSizes(Uint8List out, WavInfo info) {
  final view = ByteData.sublistView(out);
  view.setUint32(4, out.length - 8, Endian.little);
  view.setUint32(info.dataOffset - 4, info.dataLength, Endian.little);
}

/// Returns a copy of a WAV file with correct header sizes, ready to play.
Uint8List repairWav(Uint8List bytes) {
  final info = WavInfo.parse(bytes);
  final out = Uint8List.fromList(bytes.sublist(0, info.dataOffset + info.dataLength));
  _writeSizes(out, info);
  return out;
}

/// Returns a copy of a PCM WAV file with its sound played backwards.
///
/// Reverse Audio Battle records a phrase, plays it backwards, records the
/// imitation and reverses that again. Reversing means reading whole sample
/// frames from the end to the start; the header is copied unchanged.
Uint8List reverseWav(Uint8List bytes) {
  final info = WavInfo.parse(bytes);
  final out = Uint8List.fromList(bytes.sublist(0, info.dataOffset + info.dataLength));
  _writeSizes(out, info);
  final frame = info.blockAlign;
  final frames = info.dataLength ~/ frame;
  for (var i = 0; i < frames; i++) {
    final from = info.dataOffset + (frames - 1 - i) * frame;
    final to = info.dataOffset + i * frame;
    out.setRange(to, to + frame, bytes, from);
  }
  return out;
}
