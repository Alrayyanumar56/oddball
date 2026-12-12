import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:oddball/logic/wav_reverse.dart';

/// Builds a minimal 16-bit mono PCM WAV file holding [samples].
Uint8List wav(List<int> samples, {int extraChunkBytes = 0}) {
  final dataBytes = samples.length * 2;
  final extra = extraChunkBytes > 0 ? 8 + extraChunkBytes : 0;
  final b = BytesBuilder();
  void ascii(String s) => b.add(s.codeUnits);
  void u32(int v) => b.add((ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List());
  void u16(int v) => b.add((ByteData(2)..setUint16(0, v, Endian.little)).buffer.asUint8List());
  ascii('RIFF');
  u32(36 + extra + dataBytes);
  ascii('WAVE');
  ascii('fmt ');
  u32(16);
  u16(1); // PCM
  u16(1); // mono
  u32(16000);
  u32(32000);
  u16(2); // block align
  u16(16); // bits per sample
  if (extraChunkBytes > 0) {
    ascii('LIST');
    u32(extraChunkBytes);
    b.add(Uint8List(extraChunkBytes));
  }
  ascii('data');
  u32(dataBytes);
  for (final s in samples) {
    b.add((ByteData(2)..setInt16(0, s, Endian.little)).buffer.asUint8List());
  }
  return b.toBytes();
}

List<int> readSamples(Uint8List file) {
  final info = WavInfo.parse(file);
  final view = ByteData.sublistView(file, info.dataOffset, info.dataOffset + info.dataLength);
  return [for (var i = 0; i < info.dataLength; i += 2) view.getInt16(i, Endian.little)];
}

void main() {
  test('reverses the sample order and keeps the header', () {
    final original = wav([1, 2, 3, -4, 500]);
    final reversed = reverseWav(original);
    expect(readSamples(reversed), [500, -4, 3, 2, 1]);
    expect(reversed.sublist(0, 44), original.sublist(0, 44));
  });

  test('reversing twice gives back the original', () {
    final original = wav([10, -20, 30, -40]);
    expect(reverseWav(reverseWav(original)), original);
  });

  test('finds the data chunk after extra chunks', () {
    final original = wav([7, 8, 9], extraChunkBytes: 26);
    expect(readSamples(reverseWav(original)), [9, 8, 7]);
  });

  test('rejects files that are not WAV', () {
    expect(() => reverseWav(Uint8List.fromList(List.filled(60, 0))), throwsFormatException);
  });

  test('repairs a header that says the data is empty', () {
    final file = wav([7, 8, 9]);
    ByteData.sublistView(file).setUint32(40, 0, Endian.little);
    final fixed = repairWav(file);
    expect(readSamples(fixed), [7, 8, 9]);
    expect(ByteData.sublistView(fixed).getUint32(40, Endian.little), 6);
    expect(ByteData.sublistView(fixed).getUint32(4, Endian.little), fixed.length - 8);
  });
}
