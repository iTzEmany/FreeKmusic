import 'dart:typed_data';

const spectrumBands = 24;
const spectrumFps = 10;

/// `FKSP`, version, bands, fps (one byte each), frame count (u32 LE), then one byte per band per frame.
const _magic = [0x46, 0x4B, 0x53, 0x50];
const _version = 1;
const _header = 11;

/// The largest file [decodeSpectrum] can accept: 64 bands, 30 fps, 30 minutes.
const maxSpectrumBytes = _header + 64 * 30 * 30 * 60;

/// The analysis of one track: [frames] is row-major (frame, band), band 0 = lowest.
class SpectrumData {
  const SpectrumData({required this.bands, required this.fps, required this.durationMs, required this.frames});

  final int bands, fps, durationMs;
  final Uint8List frames;

  int get frameCount => frames.length ~/ bands;
}

Uint8List encodeSpectrum(SpectrumData d) {
  final out = Uint8List(_header + d.frames.length)
    ..setAll(0, _magic)
    ..[4] = _version
    ..[5] = d.bands
    ..[6] = d.fps
    ..setAll(_header, d.frames);
  ByteData.sublistView(out).setUint32(7, d.frameCount, Endian.little);
  return out;
}

/// Null = not usable, compute again. Never throws and never allocates from a declared size.
SpectrumData? decodeSpectrum(Uint8List bytes) {
  if (bytes.length < _header || bytes.length > maxSpectrumBytes) return null;
  for (var i = 0; i < _magic.length; i++) {
    if (bytes[i] != _magic[i]) return null;
  }
  final bands = bytes[5], fps = bytes[6];
  if (bytes[4] != _version || bands < 1 || bands > 64 || fps < 1 || fps > 30) return null;
  final count = ByteData.sublistView(bytes).getUint32(7, Endian.little);
  if (count == 0 || bytes.length - _header != count * bands) return null;
  return SpectrumData(
    bands: bands,
    fps: fps,
    durationMs: count * 1000 ~/ fps,
    frames: Uint8List.sublistView(bytes, _header),
  );
}
