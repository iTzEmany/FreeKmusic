import 'dart:typed_data';

import 'package:codecore/services/spectrum/spectrum_codec.dart';
import 'package:flutter_test/flutter_test.dart';

SpectrumData _data(int frames) => SpectrumData(
  bands: spectrumBands,
  fps: spectrumFps,
  durationMs: frames * 100,
  frames: Uint8List.fromList(List.generate(frames * spectrumBands, (i) => i % 256)),
);

void main() {
  test('round trip', () {
    final back = decodeSpectrum(encodeSpectrum(_data(37)))!;
    expect((back.bands, back.fps, back.durationMs, back.frameCount), (24, 10, 3700, 37));
    expect(back.frames, _data(37).frames);
  });

  test('a 4 minute track takes at most 60 kB, 1000 of them at most 60 MB', () {
    final bytes = encodeSpectrum(_data(4 * 60 * spectrumFps)).length;
    expect(bytes, lessThanOrEqualTo(60 * 1000));
    expect(bytes * 1000, lessThanOrEqualTo(60 * 1000 * 1000));
  });

  test('unknown version, wrong magic, wrong length, truncated: null', () {
    final good = encodeSpectrum(_data(3));
    Uint8List edit(int i, int v) => Uint8List.fromList(good)..[i] = v;
    for (final bad in [
      edit(0, 0),
      edit(4, 2),
      edit(5, 0),
      edit(5, 65),
      edit(6, 0),
      edit(6, 31),
      Uint8List.sublistView(good, 0, good.length - 1),
      Uint8List.sublistView(good, 0, 5),
      Uint8List.fromList([...good, 0]),
      Uint8List(0),
      encodeSpectrum(_data(0)),
    ]) {
      expect(decodeSpectrum(bad), isNull);
    }
  });

  test('a huge declared size is refused by comparing lengths, nothing is allocated', () {
    final huge = Uint8List.fromList(encodeSpectrum(_data(1)));
    ByteData.sublistView(huge).setUint32(7, 0xFFFFFFFF, Endian.little);
    expect(decodeSpectrum(huge), isNull);
  });
}
