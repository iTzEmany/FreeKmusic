import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Phase 270.3: the cover of a list row is `CcDims.rowCover` (48). A cover drawn at another row-like size in a
/// screen needs a reason here.
/// One entry per file, widget and size: a new small cover in a listed file still fails.
const _exceptions = <String, String>{
  'lib/ui/screens/stats/stats_excluded_section.dart TrackArt 40': 'Statistiche keeps its own design (phases 254-255)',
  'lib/ui/screens/memory/memory_screen.dart PlaylistCover 44': 'Memoria keeps its own design (phases 254-255)',
  'lib/ui/screens/memory/memory_screen.dart CoverImage 44': 'Memoria keeps its own design (phases 254-255)',
  'lib/ui/screens/jam/jam_parts.dart JamCover 44': 'Jam: the round 44 of its queue (Jam phases)',
  'lib/ui/screens/jam/jam_header.dart JamAvatar 40': 'round avatar of a person, not a cover',
  'lib/ui/screens/jam/jam_request_card.dart JamAvatar 44': 'round avatar of a person, not a cover',
};

final _cover = RegExp(r'\b(CoverImage|TrackArt|NetThumbnail|ArtistAvatar|PlaylistCover|SmartCover|JamCover|JamAvatar|RadioArt)\(');
final _size = RegExp(r'\b(?:size|width|height):\s*(40|44|56)\b');

/// The arguments of the call opening at [from], nested calls included.
String _call(String source, int from) {
  var depth = 1;
  var i = from;
  for (; i < source.length && depth > 0; i++) {
    if (source[i] == '(') depth++;
    if (source[i] == ')') depth--;
  }
  return source.substring(from, i);
}

void main() {
  test('row covers in lib/ui/screens are 48', () {
    final found = <String>{};
    final bad = <String>[];
    final files = Directory('lib/ui/screens').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));
    for (final f in files) {
      final path = f.path.replaceAll(r'\', '/');
      final source = f.readAsStringSync();
      for (final m in _cover.allMatches(source)) {
        final size = _size.firstMatch(_call(source, m.end))?.group(1);
        if (size == null) continue;
        final key = '$path ${m.group(1)} $size';
        found.add(key);
        if (!_exceptions.containsKey(key)) bad.add(key);
      }
    }
    expect(bad, isEmpty);
    expect(_exceptions.keys.toSet().difference(found), isEmpty, reason: 'stale exceptions');
  });
}
