import 'package:metadata_god/metadata_god.dart' as rust;

import '../tags/metadata_god_init.dart';
import 'language_refresh.dart';
import 'traits_runner.dart';

/// Tempo and intensity through the Rust bridge (its own low priority thread). An unreadable file throws.
Future<Measured> measureWithBridge(String path) async {
  await ensureMetadataGod();
  final m = await rust.measure(path: path);
  return (bpm: m.bpm, intensity: m.intensity);
}

Future<TextLanguages> languagesWithBridge(String text) async {
  await ensureMetadataGod();
  final l = await rust.languages(text: text);
  return (main: l.main, second: l.second);
}
