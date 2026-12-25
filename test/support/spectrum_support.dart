import 'dart:typed_data';

import 'package:codecore/data/db/app_database.dart';
import 'package:codecore/services/spectrum/spectrum_codec.dart';

final spectrumSample = SpectrumData(bands: spectrumBands, fps: spectrumFps, durationMs: 100, frames: Uint8List(spectrumBands));

Track spectrumTrack(int id, {String? path, int kind = 0, int durationMs = 200000}) => Track(
  id: id,
  path: path ?? '/m/$id.mp3',
  title: 'T$id',
  albumKey: 'k',
  format: 'mp3',
  durationMs: durationMs,
  sizeBytes: 1,
  mtimeMs: 1,
  hasCover: false,
  isFavorite: false,
  enrichStatus: 0,
  userEdited: false,
  missing: false,
  ignored: false,
  kind: kind,
  saved: false,
  addedAt: 1,
  playCount: 0,
  coverSource: 0,
  hiddenByFolder: false,
  excludeFromStats: false,
);
