import 'package:metadata_god/metadata_god.dart' as rust;

import '../tags/metadata_god_init.dart';
import 'spectrum_codec.dart';

/// Analysis through the Rust bridge, off the UI isolate. An unreadable or
/// unsupported file throws.
Future<SpectrumData> analyzeWithBridge(String path) async {
  await ensureMetadataGod();
  final s = await rust.spectrum(path: path, bands: spectrumBands, fps: spectrumFps);
  return SpectrumData(bands: s.bands, fps: s.fps, durationMs: s.durationMs, frames: s.frames);
}
